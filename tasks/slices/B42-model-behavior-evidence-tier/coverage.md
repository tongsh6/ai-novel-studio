# B42 · 证据完整性回补

[总任务](../B42-model-behavior-evidence-tier.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

## 12. 证据完整性回补（2026-10-29 done）

- 状态：**done（CP0 契约冻结 → 判定实现 → 反例矩阵 → CLI/结果层集成；真实模型与真实页面仍归 CP4，不由本节代签）**。
- 来源：本任务 §6/§8 的反假绿与 unknown 边界、[B39 D4](../B39-evidence-seeking-authoring.md#L344)。这是 CP1/CP2 的残余修复，不依赖 ADR-0030 Accepted。
- CP0 复现的缺陷（2026-10-28，`fixture_only=true`、`real_model_called=false`，无生产请求/模型调用）：
  1. `evaluateModelBehaviorEvidence` 只把 `binding=violated/unknown` 加入拒绝原因；构造输入满足其余身份/重复/观察链接条件、但 `binding=partial` 且有 `observation_metadata_missing` 时，仍返回 `eligible/pass`、空原因列表（反例输入与结果：`artifacts/quality-accept/b42-evidence-completeness-review/probe.json`；本证据不写 release 批次、不充当真实模型 PASS）。
  2. `evaluateEvidenceChain` 的 `verified` 只检查 base/used/metadata 三个条件，`preparation_outcome_unknown`/`stale_on_restore_unknown` 等 blocker 被吞；产物可携带自证 `binding=verified` 摘要而判定不重算。
  3. `replay_provider_called=false` 无法区分“replay 已执行且证明未调 provider”和“replay 根本没跑”，历史代码把后者写成 `false`。
  4. 场景没有“必需/不适用/未执行”声明，无法判断 A0 零探索是合法缺席还是缺证据，也无法阻止事后删要求放行。
- 结论：只把 `verified` 收紧或只要求 `verified` 都不够；需要**声明 + 逐维度完整性 + 重算 + 原因传播**四件一起，否则仍会把 partial/未知读成 PASS。

### 12.1 CP0 契约冻结（2026-10-28，additive 同版本，历史读取保留 unknown）

1. **场景必需证据声明** `quality-evidence-requirements/v1`（落点：artifact `evidence-requirements.json`、registry 场景字段或 CLI `--evidence-requirements <file>`）：
   - `{schema_version?, dimensions, note?}`；8 维度：`base_refs`、`observations`、`observation_link`、`source_metadata`、`used_context_refs`、`preparation`、`restore`、`replay`；
   - 每维度 `required` | `not_applicable`；未声明 → `required`（严格默认，忘记声明不会自动放行）；
   - 反缩水结构约束：`base_refs`/`used_context_refs` 必须 required；`observation_link`/`source_metadata` required 时 `observations` 必须 required；未知维度/非法值/未知顶层字段直接 config error（CLI exit 66/pure 函数抛错）；
   - 旧 CLI flag `--requires-observation-link` 只并入“增加要求”（observations/link/source_metadata 强制 required），不会减少声明。
2. **未执行不是不适用**：`replay_status = not_executed | no_provider_call | provider_called | unknown`（evidence-chain v1 additive 可选字段）。`provider_called` → 硬违规；`not_executed`/`unknown` → 未证明 replay 不调 provider，replay 声明 required 时按证据缺失；历史链缺字段 → `unknown`，旧布尔 `replay_provider_called=false` **不得**反推已验证。
3. **A0 合法零探索**：Base 足够场景可声明 observations/link/source_metadata/preparation/restore/replay 为 not_applicable，不因无观察被判缺失。
4. **完整性判定语义**：必需维度缺失/未知/未执行 → `evidence_missing`（67）；硬违规 → `fail`（1）；`observation_link` 在“观察与真实 provider 调用两侧都已记录、却无可判顺序链接”时按 fail（因果断言被证据否定），任一侧未记录则只算 evidence_missing（不能从缺失反推违规）；必需维度完整且无阻塞 blocker 才可 PASS。
5. **汇总硬约束**：`release-real-llm` 的 PASS 汇总要求每个 pass 场景 `evidence_completeness.status=complete`（`validateReleaseLayerSummary` 强制），不能出现“tier PASS 但场景证据不完整”。

### 12.2 实现清单

| 文件 | 行为变化 |
|---|---|
| `scripts/lib/quality/evidence_chain.mjs` | 新增 `REPLAY_STATUSES`/`EVIDENCE_DIMENSIONS`/`EVIDENCE_REQUIREMENTS_SCHEMA_VERSION`；`buildEvidenceChain` 记录 `replay_status`（旧布尔 false→unknown）；`evaluateEvidenceChain` 的 `verified` 收紧为“无任何 blocker”并返回 replay 三态；新增 `normalizeEvidenceRequirements`/`validateEvidenceRequirements`/`applyLegacyEvidenceFlags`/`evaluateEvidenceCompleteness`/`readRecordedEvidenceChain`/`readRecordedEvidenceRequirements`；`readLlmCalls` 追加 `request_params`（真实请求体采样参数白名单，供 CLI 回放身份，不读正文）。 |
| `scripts/lib/quality/release_layer.mjs` | 证据链一律重算（`evaluateEvidenceChain`），不再信任 artifact 自带 binding 摘要（不一致只记 `checks.evidence_binding_summary_mismatch`）；按声明算完整性并传播原因码；blocker 归因（声明 not_applicable 的维度不阻塞但留明细）；新增 `evidence_chain_invalid`/`evidence_requirements_invalid`/`required_*_missing` 等原因码与 `evidence_blockers`/`evidence_blocking_blockers` 明细；scenario rows 增 `evidence_requirements`/`evidence_completeness`，replay scenes 增 `evidence_binding`/`evidence_completeness`；PASS 汇总强制 completeness。非法声明 → `ReleaseLayerError(code=config)`。 |
| `scripts/lib/quality/release_layer_cli.mjs` | 读取 artifact 记录的 `evidence-chain.json`（校验失败→该场景 evidence_missing + `evidence_chain_invalid`，不 crash 整批）与 `evidence-requirements.json`（损坏→`evidence_requirements_invalid`）；新增 `--evidence-requirements <file>`（显式文件非法→exit 66）；采样参数从真实 llm-calls 请求体读取（缺失不伪造，按 `missing_model_params` 处理）；usage 更新。 |
| `quality/acceptance/evidence-schema.json` | additive：evidence-chain 增可选 `replay_status`；新增 `$defs.evidence_requirements`（quality-evidence-requirements/v1）；release_layer_summary 描述补 §12 字段与 PASS 约束；不新增必填、不升级版本、历史读取不收紧。 |
| `scripts/lib/quality/evidence_chain.test.mjs` | 34 tests（原 22 + §12 12）：replay 三态、verified 无 blocker、声明归一化/反缩水、A0/完整/缺 used/缺元数据/未跑 replay/link 分界、artifact 记录读取非法拒绝、schema 同源。 |
| `scripts/lib/quality/release_layer.test.mjs` | 44 tests（原 31 + §12 13）：完整链 fixture 改为真实证据链并声明未实现维度 N/A；partial+真实链接不 PASS（probe 同型）、伪造 verified 摘要重算后 evidence_missing、缺 used、replay required 未执行、A0 通过、旧 artifact 摘要→evidence_missing、非法声明 config、PASS 汇总完整性校验；CLI 退出码矩阵 0/1/64/65/67/69。 |

边界遵守：未改 `apps/`、`frontend/src`、产品 prompt、历史证据、`quality/acceptance/scenarios.yml` registry；未注册占位/假场景；未启动真实模型/Phoenix/Vite/Tauri；未重写旧 artifact。

### 12.3 反例矩阵与验收映射（§12.3 逐项）

| 要求（原 §12.3） | 用例 | 结果 |
|---|---|---|
| partial+真实观察链接 | 「§12 反例复现」+ probe.json 同型输入；链上 `observation_metadata_missing` | evidence_missing(67)，原因 `required_source_metadata_missing`/`observation_metadata_missing`/`required_evidence_missing`，不再 PASS |
| verified+必需 blocker | 伪造 `binding=verified` + `preparation_outcome_unknown` 且 preparation required | 重算 partial；`checks.evidence_binding_summary_mismatch=true`；evidence_missing(67) |
| 缺 used refs | `used_context_refs=null` 链 | evidence_missing(67)，`required_used_context_refs_missing` |
| 缺来源版本/覆盖 | 观察无 outcome/source_revision/coverage | evidence_missing(67)，`required_source_metadata_missing` |
| 未跑 replay | replay 声明 required + `replay_status=not_executed` | evidence_missing(67)，`required_replay_evidence_missing`，不得写成已验证不调 provider |
| A0 合法零探索 | Base recorded、used 自报告为空、其余声明 N/A | PASS(0)；requirements 结论 complete，observations=not_applicable |
| 完整正例 | 真实证据链 fixture（Base/观察/链接/used/元数据齐；prep/restore/replay 声明 N/A） | PASS(0)，`evidence_completeness=complete` |
| 旧 artifact | 仅 `binding` 摘要的骨架链 / 无记录字段 | evidence_missing(67)，不 PASS 也不误判 fail |
| CLI 0/1/64/65/67/69 | fixture CLI：pass→0、越界→1、非法参数→64、空 tier→65（既有）、缺必需→67、全 not_run→69 | 与结果层一致；空 tier 仍 not_run/65，不注册假场景 |
| `quality_accept` 分支 | 既有 `release_layer_accept.test.mjs`（0/1/64/65/67/69 + K5 + 非 release tier 不写结果层） | 211/211 quality JS 测试全过，批次退出码未被本回补改变 |

### 12.4 验证记录（2026-10-29，本地只读/纯函数，无真实模型/页面）

```bash
node --test scripts/lib/quality/*.test.mjs                     # 211/211 pass（含 evidence_chain 34、release_layer 44）
node --test scripts/lib/quality/evidence_chain.test.mjs        # 34/34
node --test scripts/lib/quality/release_layer.test.mjs         # 44/44
node --test scripts/next_task_check.test.mjs                   # 25/25（未受影响的排期检查回归）
bash scripts/quality_manifest_check.sh                         # passed（207 scenarios / 2 drafts / 209 manifests）
```

- 直接使用真实历史 artifact 的 CLI 用例保持原判定：`p1-chapter-draft-generation-native` 仍 evidence_missing/67（历史 artifact 缺 Base/元数据/重复身份），没有因新版判定被“升级”成 PASS。
- 本轮未运行 `mix test`（未改 Elixir）；未加载模型；未起 Phoenix/Vite/Tauri；probe.json 未写入 release 批次。

### 12.5 残余与接回完整闭环

1. **CP4 真实运行仍 blocked**：设计已于 2026-10-29 Accepted，剩余产品/driver/预注册/资源条件见 §10；本节历史基建修复不是 AU-15 完成。
2. **release/release-real-llm registry 仍 0 场景**：CLI PASS 分支只在 fixture 证据链上验证；首个真实场景归 CP4，`quality_accept --tier release-real-llm` 在真实场景登记前仍只会有 no scenarios/K5 evidence_missing，不得写成“tier 已非空”。
3. **声明冻结的信任边界**：完整性依赖运行前冻结的声明；纯函数层能校验声明结构（反缩水）但不能自证声明是在看到结果之前写的。CP4 预注册时应把声明写进 manifest/artifact 并留 `declared_at`/来源 ref；当前契约已支持，未新增强制执行。
4. **历史证据保持只读**：旧 artifact 不补写 `replay_status`/声明；读取一律 unknown → evidence_missing。任何历史数据修复需作者单独授权。
5. **quality schema 同源校验**：新增字段由 `evidence_chain.test.mjs` 与 schema `$defs` 交叉校验；未改 B41 `quality-verdict/v2`。

恢复：先复现 probe.json 反例，审读 §6/§8/§11、`quality/acceptance/tiers.md` §必需证据完整性 与 B39 §9，再改判定；不得通过放宽声明/删除维度让测试变绿。排队与实现完成不构成降低通过标准的作者裁决，也不代替 CP4。

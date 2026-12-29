# B42 · 实际请求的来源绑定及余项

[总任务](../B42-model-behavior-evidence-tier.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

## 13. 元原则整改：实际请求输入绑定

- 状态：**CP0–CP3 done（2026-10-30）；CP4 真实运行仍 blocked**。本节整改只动质量证据归一化/判定/读取与结果层，不动产品内容/provider/数据库；§12 历史交付保留。
- 来源：[元原则审查 F05](../../2026-10-27-design-to-execution-reconciliation.md#164-九类现役偏离与修复归属) 与已有纯函数反例：请求观察引用明确为空，当前 `time_order` 仍可令绑定为 verified。§12 历史完成只覆盖当时列出的完整性问题，不关闭这一新缺口。
- 元原则：M3 要求真实观察进入真实请求。时间先后只用于验证顺序；工具返回、APP记录、反向索引和存盘 binding 摘要都不能单独证明请求实际包含材料。
- 证据目录：CP0 复现/对照 `artifacts/quality-accept/b42-binding-cp0/{probe-pre-fix.json,probe-after-fix.json,probe.mjs}`；CP2 CLI/只读回归 `artifacts/quality-accept/b42-binding-cp2/`。基线 HEAD `e1685675` + 2026-10-30 文档队列 WIP；两个 probe 分别记录旧/新 `evidence_chain.mjs` sha256，纯函数调用，无 provider/model/页面/服务。

### 13.1 CP0：真实来源、字段与历史兼容（2026-10-30 done）

#### 13.1.1 来源核对（已核实事实）

| 事实 | 位置 | 兼容/整改含义 |
|---|---|---|
| 请求侧观察关联目前无生产写入 | B39 §9 字段映射表；`readLlmCalls`（`evidence_chain.mjs` :1057）与 `readArtifactEvidence`（:1169）不产出 `request_observation_refs` | 历史/当前真实链只能 unknown；不能把时间顺序当输入证据 |
| 缺失与显式空数组被归一成 `[]` | `normalizeProviderCall`（:298）与 `normalizeObservation`（:263）用 `?? []`；`buildObservationLinks`（:365）无显式引用时按时间顺序兜底 | 必须引入 recorded/unknown 三态；显式 [] = “明确未包含”，缺失 ≠ 未包含 |
| 反向关联被当作有效链接 | `observed_in_calls` 只参与 explicit 链接，未与请求侧交叉核对 | 反向声称只作交叉核对；矛盾保留为违规 |
| 自报告 used refs 无调用归属 | 真实 `quality_action` 帧只有 used_context_refs、无 provider_call_ref（抽查 16 处 co-occurrence 均为 null）；`readArtifactEvidence`（:1147/:1185）拍平成整 run 并集 | used 必须绑定报告调用；无法定位 → evidence_missing，不猜最后一次调用 |
| real 标记可被手填 | `normalizeProviderCall`（:310）`raw.real===true \|\| class===real_model` | real 只由 provider 分类决定；手填冲突记违规 |
| 判定信任序列化缓存 | `evaluateEvidenceChain`（:639）直接读 chain 上 links/blockers/violations/unbound | 必须从原始字段重算；缓存仅比对，不一致 → `evidence_chain_derived_mismatch` |

#### 13.1.2 复现（CP0 pre-fix）

纯函数 probe 覆盖 §13 反例：C1 请求关联缺失、C2 请求显式空数组、C3a 仅反向声称、C3b 反向声称与请求矛盾、C4 多观察部分覆盖、C5 used 借用其他调用、C6 自证缓存、C8 确定性 provider 手填 real —— **8 例均 verified**（应为 partial/violated）；C7a 逆序已 violated；C7b 时间缺失只 partial 但原因不可区分；C9 合法关联、C10 A0 为合法对照。证据：`probe-pre-fix.json`（旧模块 sha256 记录在文件内）。

#### 13.1.3 判据冻结（additive 于 quality-evidence-chain/v1）

1. **输入侧三态**：`observations[].observed_in_calls_status`、`provider_calls[].request_observation_refs_status` ∈ `recorded|unknown`；缺失=unknown；显式 `[]`=recorded。历史链缺字段 → unknown（不反推送达/未包含，也不授信）。
2. **inclusion 只来自请求侧同源记录**：某真实调用 `request_observation_refs`（recorded）包含该 `observation_ref`，且 `ordered !== false`。
3. **顺序≠包含**：`observation_to_provider_call[].includes_observation ∈ true|false|null`；time_order 只证明先后；`linked_by` 语义写入 schema 描述。
4. **反向声称只作交叉核对**：仅 `observed_in_calls` → inclusion unknown（不足）；与请求记录矛盾 → `observation_link_conflict` 违规。
5. **显式否认**：请求记录明确未包含且观察侧无声称 → `includes_observation=false`；场景 required 时 observation_link 记 fail（`observation_not_linked`），不因缺失而误判。
6. **used 信用绑定报告调用**：新增 `used_context_refs_provider_call_ref`；信用集合 = Base ∪ 该调用请求实际包含观察的 refs/source_refs；used 非空但报告调用缺失 → `used_context_refs_call_unknown`（evidence_missing）；集合外 ref → `unbound_ref` 违规（detail=`not_in_reported_call` / `outside_base_and_observations`）。
7. **逐观察完整性**：observation_link 存在当且仅当每个观察都有真实请求包含链接（不再由“任一有效链接”代签）。
8. **真实模型身份**：`real` 只由 provider 分类决定；`real_claimed=true` 但分类非 real_model → `deterministic_provider_claims_real` 违规。
9. **重算不信缓存**：判定从原始字段重算；序列化 links/blockers/violations/unbound 仅比对，不一致 → `evidence_chain_derived_mismatch`（binding 不得 verified；release 层 evidence_missing）。
10. **判定分界**：recorded 矛盾/否定 → violated（fail）；unknown/缺失 → partial/blockers（evidence_missing）；包含成立但时间缺失 → `observation_call_order_unknown`（partial）；A0（observations 声明 N/A）与 Base 足够 + used 显式空不受影响。
11. **版本与兼容**：仍 `quality-evidence-chain/v1`；新字段全部可选（schema `$defs.evidence_chain` 同步）；历史 artifact 只读、不补写；不新增 PASS。

### 13.2 开工七问与验证范围

1. **Contract**：ADR-0030/VS-00K 的观察因果与引用真实、B39 D1/D4/D7、现有 evidence-chain/requirements/结果层退出码与历史兼容。
2. **Invariant**：无请求侧同源证据不标 verified；显式未包含不能得到 used 信用；缺失诚实 unknown/证据不足；原材料/历史证据不改写，机制与实模分层。
3. **Boundary**：质量证据归一化/判定、schema 的必要兼容、CLI和结果层及对应测试；不借整改修改产品内容、provider或数据库。
4. **Consumer**：证据链读取/校验与 release-real-llm 实际 CLI/汇总。B39/B27负责真实材料来源，分层规则不能变成另一个真源。
5. **Proof**：§13.3 反例矩阵 + 合法对照 + 旧 artifact 只读兼容 + 解析→判定→CLI/汇总的原因和退出码一致；原必需维度不缩水。
6. **Acceptance Driver**：工程消费者由真实 CLI 在隔离合成材料上验证（§13.4）；CP4 的真实模型/页面仍需原产品、driver、预注册及资源条件。本步通过不能代签它们，产品验收感知 no。
7. **Exploration**：不新增小说要素或探索工具；只核证据关系。实际观察/请求和 used refs 同源的产品闭环继续归 B39/B27，不能用专用 packet 补漏。

### 13.3 CP1：反例固化为正式回归（done）

| 反例 | 用例/断言（`evidence_chain.test.mjs`） | 修复后结果 |
|---|---|---|
| C1 请求关联未记录 | `§13 C1`：time_order link `includes=null`、blocker `observation_inclusion_unknown` | partial；不得 verified |
| C2 请求明确空数组 | `§13 C2`：includes=false；used 依赖 → `unbound_ref` | violated；completeness fail |
| C3a 仅反向声称 | `§13 C3a` | partial |
| C3b 反向声称与请求矛盾 | `§13 C3b`：`observation_link_conflict` | violated |
| C4 多观察部分覆盖 | `§13 C4`：`observation_not_included_in_request` + completeness fail | 不得 verified |
| C5 used 借用其他调用 | `§13 C5`：`unbound_ref` detail=`not_in_reported_call` | violated |
| C6 自证缓存 | `§13 C6`：重算 + `derived_mismatch=true` | partial |
| C7a 逆序 | 既有 `observation_after_provider_call` | violated |
| C7b 时间缺失 | `§13 C7b`：`observation_call_order_unknown` | partial，不 fail |
| C8 确定性 provider 手填 real | `§13 C8`：real=false + `deterministic_provider_claims_real` | violated |
| C9 合法关联 | `§13 C9` | verified（合法对照） |
| C10 A0 零探索 | `§13 C10` | verified / completeness complete |
| 旧链缺字段 | `§13 历史链缺 request refs 状态`：validate 通过、unknown 重算 | partial；原件字段不补写 |

实现清单：

| 文件 | 行为变化 |
|---|---|
| `scripts/lib/quality/evidence_chain.mjs` | 新增 `RECORDING_STATUSES`；normalize 记录三态；`buildObservationLinks` 拆分请求包含/反向声称/顺序；新增 `deriveEvidenceFacts` 从原始字段重算 links/blockers/violations/used 信用；`evaluateEvidenceChain` 重算 + `derived_mismatch`；`evaluateEvidenceCompleteness` 逐观察包含 + fail/missing 分界；`validateEvidenceChain` 校验新可选字段；`readLlmCalls`/`readArtifactEvidence` 只在真实记录存在时透传 request refs，并支持选项式报告调用归属 |
| `scripts/lib/quality/release_layer.mjs` | 新 blocker→维度映射；`derived_mismatch` → `evidence_chain_derived_mismatch`（evidence_missing）；REASON_CODES 登记 |
| `quality/acceptance/evidence-schema.json` | additive：记录三态、`includes_observation`、`used_context_refs_provider_call_ref`、违规码、binding 计数/`derived_mismatch`；不升级版本、不加必填 |
| `scripts/lib/quality/evidence_chain.test.mjs` | 49 tests（原 34 + §13 15）：反例矩阵、unknown/denial 分界、历史链兼容、schema 同源 |
| `scripts/lib/quality/release_layer.test.mjs` | 45 tests：fixture 补请求包含/报告调用；denial→fail 与 unknown→evidence_missing 分界 |

### 13.4 CP2：解析/读取/schema 兼容 + CLI/汇总回归（done）

- `node --test scripts/lib/quality/*.test.mjs` → **228/228 pass**（evidence_chain 49、release_layer 45、其余不变）。
- `bash scripts/quality_manifest_check.sh` → passed（207 scenarios / 2 drafts / 209 manifests；yaml=6.0.3）。
- 实际 CLI：真实历史原生 artifact（116 文件）→ `release_layer_cli summarize --tier release-real-llm` exit 67 `evidence_missing`（`mechanism_layer_missing`）；命令前后全文件 sha256 **unchanged=true**。旧记录不能被新判据升级为 PASS，也未被误判 fail。证据：`artifacts/quality-accept/b42-binding-cp2/{summary.md,cli-historical.json,historical-readonly-hashes.json}`。
- 历史链结构兼容：缺 §13 字段通过 validate、按 unknown 重算、字段不被补写（测试断言）。

### 13.5 CP3：残余与承接（done，登记不代签）

1. **生产侧缺口（B39）**：writer prompt 当前不写 observation refs（B39 §9 表），`used_context_refs` 帧无报告调用归属。B39 CP1 必须产出 `request_observation_refs`/`observed_in_calls`/报告调用 ref；此前真实链只能 partial/evidence_missing，CP4 不得运行或 PASS。
2. **CP4 仍 blocked**：真实模型/页面/预注册/资源条件不变（§10）；本节修复只是判据与基建，不是 AU-15 完成。
3. **历史证据只读**：未回填任何旧 artifact；任何历史数据修复需作者单独授权。
4. **B41 verdict 未改**：`quality-verdict/v2` 与 release 退出码语义不变。
5. **声明冻结信任边界**：evidence-requirements 仍由运行前冻结；本判据不能自证声明在看到结果前写（§12.5 残余保留）。

### 13.6 checkpoint 状态

| CP | 完整交付 | 状态 |
|---|---|---|
| CP0 | 核原始来源、字段与历史兼容，明确真实关联/未知/矛盾/不适用及输出调用范围；形成可执行反例清单 | **done（2026-10-30）**：§13.1，probe-pre-fix.json；判据 11 条冻结 |
| CP1 | 将反例固化为失败测试后修改共享判定内核；请求关联和 used 信用同源，避免只删一个 fallback 留下旁路 | **done（2026-10-30）**：§13.3，49 evidence chain tests + 45 release tests，probe-after-fix 8 例修复 |
| CP2 | 必要解析/读取/schema 兼容及实际 CLI/汇总回归，旧记录不能自证，原件不变；正反例与退出原因一致 | **done（2026-10-30）**：§13.4，228/228、manifest check、真实历史 artifact CLI 67 + sha256 unchanged |
| CP3 | 整理局部证据、剩余真实采集/模型/页面缺口与原 owner 承接，复核新判据未反向伪造输入或削弱验证 | **done（2026-10-30）**：§13.5；B39 采集缺口与 CP4 blocked 如实登记 |
| CP4 | AU-15 A0/A1/A2 预注册与真实运行 | **blocked**：见 §10，本整改不解除 |

### 13.7 收口门禁（2026-10-30，B42 §13 commit `8219061c` + 本节文档）

| 门禁 | 命令 | 结果 | 证据 |
|---|---|---|---|
| 质量库测试 | `node --test scripts/lib/quality/*.test.mjs` | **228/228 pass**（evidence_chain 49、release_layer 45） | `artifacts/gates/2026-10-30-b42-s13/` |
| 清单检查 | `bash scripts/quality_manifest_check.sh` | passed（207 scenarios / 2 drafts / 209 manifests） | 同上 |
| 后端 | `mix format --check-formatted`、`mix compile --warnings-as-errors`、`mix run scripts/arch_check.exs`、`mix test` | 全 exit 0；9 apps **2344 tests / 0 failures** | `backend.log` |
| 循环/架构 | `mix xref graph --format cycles --fail-above 0`、`arch_check` | No cycles found；架构检查通过 | `mix-extra.log` |
| ADR 追溯 | `mix run scripts/adr_trace.exs` | 30/30 Accepted、338 refs、0 pending | `mix-extra.log` |
| 不变量 | `run_i3_nonce` / `run_i1_causal` / `run_i2_variation` | I3 3/3、I1 4/4、I2 3/3 disjoint / 0 violations | `mix-extra.log` |
| 前端 | `pnpm typecheck && pnpm lint && pnpm test`；`pnpm build`；`frontend_audit.sh --quick`；`check_design_trace.sh` | 40 files/625 tests pass；build pass；audit PASS；design trace PASS | `frontend.log`、`frontend-extra.log` |
| 任务收口 | `bash scripts/task_done.sh --slice b42-s13-binding --quick` | exit 0；manifest `artifacts/task-done/20261030T124527Z/manifest.json`；UI evidence not required（未改前端/UI） | `task-done.log` |
| 静态扫描 | `bash scripts/ai_static_scan.sh --top 10` | exit 0；19/20 checks pass；gitleaks 4 条历史命中均既有 disposition（touched files 0），未新增/未放宽规则 | `static-scan.log`、`artifacts/static-scan/top10.md` |
| 排期检查 | `node scripts/next_task_check.mjs`、`node --test scripts/next_task_check.test.mjs` | ok；27/27 | 本机输出 |

- 未改产品代码（apps/、frontend/src、mix.exs、config/ 零 diff）；未启动真实模型/Phoenix/Vite/Tauri；未回填历史 artifact。

### 2026-12-06 代码必要性收敛：退役独立二次报告系统

按作者从外到里、从大到小及保留方举证的裁决，删除 `evidence_chain.mjs`、`native_run_manifest.mjs`/CLI、`release_layer.mjs`/CLI（共 3,827 行）与 `quality_accept.sh` 的专属报告接线。现役 release 无登记场景，三个 release-real-llm 登记均 blocked；旧汇总仅在批次退出后告警，不是现役独立 gate。保留单场景实际验证、原始证据、B41 verdict/batch、缺证阻断及原 §6/§12/§13 的业务判据和真实模型独立审阅责任；AU15/B71 等现役入口按实际有效证据承接，尚未通过项保持原状态。历史 sidecar/schema/报告只读释证，不为历史格式保留执行器或新建报告系统。本次只退役旧实现，不签 CP4，不创建数据库或调用模型。

外层继续收敛：旧 `quality/acceptance/evidence-schema.json`（1,474 行）没有现役执行消费者，连同历史兼容描述从当前树退役；解释历史 sidecar 时按原件对应提交读取 Git 历史。真实证据原件与现役 verdict schema、业务判据不变，不新建替代 schema。

继续退役旧 `au15_preregistration_check.mjs`（338 行）：它只为旧 Strata v1 准备材料生成第二份就绪报告，没有现役代码调用者，且不授予运行资格；历史 §10.1 的报告与原始预注册保持原样。实际运行前检查由相应原生批次入口承担，当前 Splash 路径仍须按 §10 完成预注册、资源授权、实际运行与独立语义复核；不以本次删除代签 CP4，也不复活旧准备报告系统。

继续退役通用 tier 批量执行与汇总；`release-real-llm` 的实际模型行为义务仍依本任务 §6/§10，由明确选定的原生场景和任务专属批次证明。旧通用批次记录只读保留，不重新启用历史命令，不签 CP4。

### W2 后续：旧真实模型专属入口整体退役（2026-12-06）

原 release-real-llm 三个 blocked 登记及仅服务旧 B27 M1/M2、AU15、B70 Strata holdout 的执行资产退役，详见各原任务。保留 B42 §6/§10/§12 的真实前置创作与采纳、实际请求/观察/used refs、关键场景独立重复与保留措辞、零越权、完整失败分母、模型语义/文学独立审阅及资源约束。现役入口以真实 B71/B33/R18/B94 任务及原判据为准，当前无 release-real-llm 注册不是实际语义已通过。旧原始证据、预注册与失败保持；当前未执行，不签 CP4。

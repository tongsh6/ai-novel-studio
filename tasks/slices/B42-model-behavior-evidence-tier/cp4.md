# B42 · CP4 实际运行、阻塞和准备

[总任务](../B42-model-behavior-evidence-tier.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

## 10. CP4：blocked 登记（不执行、不代签）

见 §6.5。当前登记：

- 状态：`todo`（2026-11-13 作者选 A：用 Splash 补 AU-15 预注册/driver，先跑 A0/A1/A2）；尚未注册可执行场景、未运行真实模型、无模型行为 PASS。预注册与 driver 设计可先准备，不能将整项工作都视为作者阻塞。
- 已解除：作者于 2026-10-29 明确接受 ADR-0030、VS-00K、AU-15 为 B39 实施基线，记录见 [B39 §9.7.17](../B39-evidence-seeking-authoring.md#9717-c01-实施基线收口)。
- 剩余前置：B39 场景所需产品接线与最小准备判断、外部 driver/verifier 和可执行场景登记、运行前参数/必需证据预注册、真实 provider 可用性与单槽模型窗口；设计接受不自动满足这些条件。
- 恢复顺序：按已接受 AU-15 与 B39 CP 设计预注册/driver → 所需产品接线就绪 → 冻结自然输入、参数、必需证据、关键缺事实场景≥2独立重复及失败分母 → 协调资源窗口并真实运行 → 分别记录机制/实模/原生交互。文学评价仍交 I10。
- 不得以历史探索场景、stub 批次、HTTP 200、旧 summary 代替；缺凭据只标 blocked。

### 2026-11-13 作者选 A：Splash 启动 AU-15 真实求证

- **决策**：作者选择 A——用 Splash（`local/Q4-PLE4`）补 AU-15 预注册/driver，先跑 A0/A1/A2（关键缺事实场景至少 2 次独立重复），再逐步 B1/B2/C1/C2。
- **预注册**：`artifacts/model-contracts/b42-au15/preregistration-splash-20261113.json`（场景、模型、预算、判据、证据目录；先冻结后执行）。
- **边界**：机制证据与模型行为证据分层报告；不新增产品分支/专用 packet；文学质量仍归 I10；失败只读保留。
- **下一步**：先注册场景 + driver，再跑 A0/A1/A2；不把确定性证据冒充实模。

### 10.1 AU-15 预注册与 driver 准备

- 状态：**done（2026-10-31 B42-PREP 准备完成：预注册/场景/harness/预算/证据维度就绪检查与矩阵可审阅；D6-A setup、作者语义裁决、资源窗口仍 blocked，真实运行未开始）**。
- 范围与来源：消费已接受的 [AU-15](../../../docs/design/acceptance/author/AU-15-evidence-seeking-authoring.md)、[VS-00K](../../../docs/design/contracts/VS-00K-evidence-seeking-authoring-contract-pack.md)、B39 §4/§9 的既有 CP 与预注册，以及本任务 §6/§12 的证据词表和完整性规则；只细化准备步骤，不改通过阈值、失败分母或作者裁决。
- 下一步：核对 A0/A1/A2 与后续场景的产品接线、真实 Tauri 外部驱动入口、verifier 采集点和现有证据适配，形成缺口—owner—依赖矩阵；将运行前必须确定的自然输入、保留措辞、参数、重复安排、必需证据与结果判定落实成可审阅预注册方案。未就绪入口写明依赖，不以占位/blocked 假场景填满 registry。
- 准备交付物：区分真实创作/采纳 setup 与测量 run，说明样本来源、版本、适用性与复用条件；列出用户操作→请求/观察/产物→持久事实→页面反馈的 driver/verifier 路径；对接 Base、观察、后续请求、used refs、准备结果、恢复/replay 与模型/driver 身份，区分 unknown、not_executed、evidence_missing 和明确失败。独立重复、保留措辞与失败分母沿已接受契约，不因当前难以采集而删要求。
- 完成边界：准备 checkpoint 完成只表示方案、接口与依赖可审阅，不能把产品接线、真实场景登记、模型资源窗口或运行结果标为完成。B39 所需能力就绪后才冻结可执行版本并登记场景；资源安排明确后再真实运行。文学收益仍归 I10，B27 的独立语义 rubric 不并入 AU-15。
- 归属：B42 负责证据与运行前声明，B39 负责产品与场景语义；本项可先推进，不加载模型、不写产品数据、不改历史 artifact，也不替作者安排评审人或新增资源授权。

### 10.1 准备交付记录（2026-10-31）

- 新增只读检查器 `scripts/au15_preregistration_check.mjs`：读取 `artifacts/model-contracts/b39-cp1/au15-preregistration.json` + 场景 manifest + harness 文件存在性，输出 `artifacts/b42-prep/readiness.{json,md}`；**不加载模型、不调 provider、不写产品数据**。
- 就绪矩阵（当前 `overall=not_ready`）：
  - ready：预注册 schema/single_slot+unload/budget（input 120s、turn 360s、heartbeat 10s、A1_A2_runs=2、retries=0）/no_run_until/证据维度 9 项/scenario blocked+strata+iq3_s/harness 文件存在；
  - blocked：**D6-A 前置未满足**（真实模型创作+外部页面采纳）、**作者/指定评审语义裁决未完成**、**作者资源窗口未授权**、**B39 D6-A setup 与测量分账未就绪**。
- 测试：`scripts/lib/quality/au15_preregistration_check.test.mjs` 验证 exit 0、overall=not_ready、四类 blocker 存在且 mode 为 preparation-only；`node --test scripts/lib/quality/*.test.mjs` 281/282（剩余 1 项为既有 release-real-llm known_fact 期望漂移，另记）。
- 准备边界：未登记可执行场景、未产生新 PASS、未改阈值/失败分母/作者裁决；真实运行仍须 B39 接线 + 资源窗口 + 作者评审。


## 11. 本轮验证与残余（2026-10-27，Lead 裁决后更新）

**门禁与证据命令**

```bash
node --test scripts/lib/quality/*.test.mjs    # 182/182 pass（B41 96 + CP1 31+9 + 静态回归 3 + CP2 22 + CP3 21）
bash scripts/quality_manifest_check.sh        # passed（212 scenarios / 2 drafts / 214 manifests）
git diff --check                              # clean
bash scripts/quality_accept.sh --tier release-real-llm        # exit 65（no scenarios，registry 空；既有行为不变）
node scripts/lib/quality/release_layer_cli.mjs summarize --tier release-real-llm  # exit 65 not_run/empty_tier
```

**Tier 所有权与阻塞（Lead 裁决：不注册占位/blocked 假场景）**

- `release`：确定性机制证据层；首批候选来自 B40 重锚后的既有 deterministic 场景，待 release gate 启用后按需迁移/登记。
- `release-real-llm`：真实模型行为证据层；首个真实场景 = AU-15 A0/A1/A2（CP4，ADR-0030 Accepted 后才预注册/真实运行）。
- 因此 registry 为空是**已知未闭环事实**（不是 PASS，也不是"tier 已非空"）；结果层以 `not_run + empty_tier + exit 65 + known_fact` 如实记录。详见 `quality/acceptance/tiers.md`。

**Known-gap 候选（交 Lead 统一登记 `quality/acceptance/known-gaps.md`；本 slice 不直接改该文件）**

| # | 候选 | 证据路径 | 缺什么 / 为什么不能补写 |
|---|---|---|---|
| K1 | 历史原生/实模证据缺 CP2 证据字段 | `artifacts/quality-accept/b42-cp1-cp3/evidence-chain-p1-chapter-draft-generation-native.json`（p1 native）、`evidence-chain-agentic-loop-plan-replan-reasoning.json` | 缺 `base_refs`、观察 `outcome/source_revision/coverage`、`preparation_outcome/stale_on_restore`；旧 artifact 未记录这些字段，补写等于伪造证据 → 只能 `binding=unknown/partial`、旧证据不得提升为模型行为 PASS |
| K2 | 历史原生/实模证据缺 CP1 模型行为判据元数据 | `artifacts/quality-accept/b42-cp1-cp3/`、p1 native artifact | 缺 `retention_wording{text,ref,tuned:false}`、独立 `attempts.json`（≥2 次）、显式 `params`/`actual_model` 来源；无法从旧日志反推 → release-real-llm 只能 evidence_missing(67) |
| K3 | `release`/`release-real-llm` registry 空、release gate 未启用 | `quality/acceptance/tiers.md`、`scenarios.yml`（无该 tier 场景） | 不是能力缺失而是**有意未闭环**：占位/blocked 假场景会制造覆盖假象 → 保持空并登记，按 tier 所有权等待 B40 重锚 / CP4 |
| K4 | ~~`quality_accept.sh` 既有（B41 代码）CJK 变量名 latent bug~~ **已修复（Lead 批准）** | `scripts/quality_accept.sh`（4 处改 `${var}`）；`scripts/lib/quality/quality_accept_shell_safety.test.mjs`（静态回归） | `$scenario_id：`/`$e2e_rc）` 等 `$var` 后紧跟全角字符被 bash 并入变量名，`set -u` 下 unbound/退出码异常，破坏 e2e aggregate 65/67/69 透传。已全部改 `${var}` 并加静态回归测试（双引号内 `$var`+非 ASCII 必须花括号）；正常路径行为不变 |
| K5 | ~~真实 provider pass 无 verdict 仍计 batch pass~~ **已修复（Lead 裁决按 evidence_missing）** | `scripts/quality_accept.sh` run_scenario（`verdict_rc==2` 分支）；`release_layer_accept.test.mjs` K5 用例 | `record_verdict pass` 返回 2（真实 provider 无模型行为证据）时不再继续 `passed`：单场景 exit 67、批量记 evidence_missing（不计 PASS）；确定性 provider 既有路径 0/64/65/67/69 与批次 0/1/69 有回归测试确认不变 |

**其他确认**

- `accept_verdict.mjs` 真实 provider 分支**保持 B41 语义未动**（`provider != slice_verify` 的 pass 返回 2、不写 PASS verdict；本 slice 未修改该文件）。
- `scripts/lib/README.md` 索引由 Lead 收口；本 slice 未改。
- `quality/acceptance/known-gaps.md` 归 B40/Lead，本 slice 未直接修改，只在上表提交候选。
- 真实模型窗口（单槽）未使用；本轮未加载/卸载模型，未起 Phoenix/Vite/Tauri。

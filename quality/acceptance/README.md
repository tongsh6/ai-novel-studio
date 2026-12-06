# Scenario Acceptance

## 固定输入与协议候选

[fixtures 总索引](fixtures/README.md) 收录现役 B27/正文质量固定输入与 [VS-00M 历史主样例](fixtures/model-interaction/README.md)。后者仅供阅读，旧离线 checker 与派生样例已退役，不进入正式场景的 active/PASS 口径。

本目录保存桌面原生场景化验收 manifest。Manifest 说明验收标准和证据要求，不替代外部原生 driver。本项目是 **Tauri 2 桌面应用**（见 AGENTS.md Desktop-First）：正式作者界面与桌面生命周期验收**仅以真实 Tauri 窗口/WebView、实际桌面 bridge 与真实后端为准**，由外部系统级驱动（macOS AX / CGEvent）操作真实窗口并采集原生证据；浏览器/Headless Chromium 场景验收体系（`--surface browser`、`slice_verify.sh`、`frontend/slice-verify/*`）已彻底退役移除。原生执行受阻或缺外部模型凭据时保留真实 `blocked` / `evidence_missing`，绝不静默降级。

退役场景同步核对 Accepted ADR 的 `enforced_by`：只关联确实承接对应义务的现役场景，旧场景未被完整承接的有效判据用 `pending:` 说明并保留原版本出处。引用存在只证明追溯可达，不证明场景已执行或通过；不因删除浏览器驱动销账业务义务。

## Entrypoints

```bash
bash scripts/quality_manifest_check.sh
bash scripts/quality_accept.sh --list
bash scripts/quality_accept.sh <scenario-id> --surface tauri
```

## Files

- `scenarios/*.yml` 是桌面原生场景唯一事实源；直接发现目录，文件名与 id 一致，不再维护总表。`scenarios/README.md` 仅为阅读导航。
- `tiers.md` 解释现役 manifest 分类标签；标签不负责调度。运行结果直接使用实际原生 `summary.json`、原始证据与本次退出码；历史 verdict/sidecar 原件保留在原批次和 Git 历史中。
- `known-gaps.md` 登记当前不可作为 gate 执行的 blocked 场景，并用 `implementation_missing / driver_stale / evidence_missing / retired / reanchor_pending / credential_blocked` 区分根因类型（B41 CP5）。
- `fixtures/prose-quality/` 是 VS-00E 质量基线坏样本（CP0 建立），供 validator / acceptance 对照固定输入衡量质量；见该目录 `README.md`。
- `fixtures/b27-semantic-cases/` 是 B27 §6.1 真实模型语义验收的 20 例案例卡、原始输入快照与旧规则臂 hash（CP0 建立）；见该目录 `README.md`。
- `author-behavior/` 保存冻结作者目标、状态、原话及独立判据；现役 B71 原生实模入口通过 `author_behavior_live_cases.mjs` 读取和校验。旧离线判卷、覆盖汇总、PR 子集和失败转回归工具已退役，历史原件只读保留；不另建框架。
- B27 M1/M2、B39 AU15 A0/A1/A2/D6-A 与 B70 旧 Strata holdout 专属执行资产于 W2 退役。真实供给/按需求证/观察与 used refs、真实前置创作采纳、未完成模型语义及独立评审义务仍分别归 B27/B39/B70/B42 原任务。后续必要实测复用现役 B71/B33/R18/B94 原生入口和统一天龙素材，按原判据另行核定适格前态、实际自然输入与模型预算；不把替代入口存在当作原义务通过。
- B70/B71 现役真实作者行为入口为 `B71_SLICE=b71-first-consumer B71_PROVIDER=splash` 及已登记的冻结 case/预注册，沿 `native_b71_batch.sh`；旧 Strata holdout 预注册生成器与 blocked manifest 不再维护。

## Anti Hooks

Manifest 中的 `anti_hooks` 必须明确声明产品代码不需要验收专用逻辑：

```yaml
anti_hooks:
  product_acceptance_logic_added: false
  data_testid_required: false
  hidden_dom_metadata_required: false
  product_autorun_required: false
```

## Manifest 解析与校验（B41 CP1）

- **标准解析器（唯一）**：各场景 manifest 经 PyYAML 6.0.3（`scripts/lib/quality/yaml_bridge.py`）解析；非法 YAML、重复键、非单文档直接失败。**禁止**手写 YAML 解析；门禁与执行入口均消费 `scripts/lib/quality/manifest.mjs`。
- **本地依赖**：`python3 -m pip install 'pyyaml==6.0.3'`。缺失时门禁硬失败并给出安装提示，不静默放行。CI 在 quality-manifest job 内用固定版本 venv 安装。
- **入口**：校验 `bash scripts/quality_manifest_check.sh`；查询 `node scripts/lib/quality/manifest_cli.mjs list|field`；`quality_accept.sh` 在本次 runner 成功后调用同一 CLI 的 `evidence <scenario-id> <artifact-dir>` 直接检查证据。单场景执行和列表查询均进行 manifest 校验（失败退出 66），不接受环境变量代签。
- **真实入口**：五个必需核心场景必须存在；所有 active 场景均须存在于原生 runner 实际列表。专项原生入口由原任务及 driver 直接承接，不要求额外复制通用 manifest，不维护逐场景例外名单。blocked 或专项场景不因此获得 PASS。
- **状态与身份**：每份文件必须显式声明 `status: active|blocked|draft`，id 与文件名一致。blocked 必须有 `blocked_reason`，draft 必须有 `status_note`。缺状态拒绝，draft 永不进入通用执行列表、永不计 PASS。执行结果状态 `pass|fail|skipped|not_run|evidence_missing` 与场景状态分离。
- **证据词表**：`evidence.required` 只接受 `manifest.mjs` 中 canonical kind；场景特定文件放 `evidence.required_artifacts`（`artifacts/` 下 repo 相对路径）；按 provider 条件出现的证据用 `evidence.conditional_required: [{kind, when}]`。不再维护旧 token 迁移映射。

## 单场景执行与退出码

按当前任务的实际验收义务显式选择场景 ID：`bash scripts/quality_accept.sh <id> [--surface tauri] [--provider ...]`。通用 tier 批量调度及 `quality-batch/v1` 汇总已于 2026-12-06 退役；历史批次原件保留，不为其维护执行器。现役任务专属批次仍按相应真实场景、冻结输入、资源授权和独立判据执行。

2026-12-06 W2：六套确定性批次编排由现役 `quality_accept.sh → tauri_slice_verify.sh` 管理；B26/B28 旧失锚矩阵、B27/AU15/B70 三套旧实模登记及其专用执行资产退役。当前 33 active、0 blocked、1 draft（未闭环实模/页面义务仍在原任务，不因退役登记而 PASS）。具体冻结输入、独立语义审阅与资源授权不变。

- `0` pass；`1` fail；`64` usage；`65` blocked（不启动驱动）；`66` manifest/gate 配置错误；`67` evidence_missing。实际 runner 的非零失败仍如实保留。
- runner 成功但缺必要证据不得记 PASS。未执行、缺证和 blocked 不视为通过。不得以局部通过代签任务完整义务。

## 原生结果与证据完整性（2026-12-06 W2 收敛）

- 场景 driver/verifier 只基于本次实际原生运行事实核业务判据并写 `summary.json`，保留原始 AX/截图、`native-transport.jsonl`、真实请求/响应、日志及必要只读持久事实。退役通用 verdict schema/writer/reader、B71 重复 checks/behavior verdict 与扁平 WS 帧副本，不替换历史原件。
- `quality_accept.sh` 只有在本次 runner 退出 0、同场景实际 Tauri 摘要可读且无显式失败、manifest 必需证据全部存在，并使用确定性 slice_verify 时才返回 0（仅机制层）。`manifest_cli.mjs evidence` 只核证据完整性，不独立证明业务通过；浏览器、错误场景摘要、缺证均拒绝。
- 真实 provider 仍返回 67，独立语义审读及完整实模义务由原任务与真实场景承接；不以 HTTP 200 或 summary 代签。Git 受测身份、运行退出、原始证据及实际签收范围按 quality-gates §2.3.1 在原任务核实。
- 不再生成独立 verdict 或归档自身的二次结果；当前有效批次路径由现役 runner 返回，过去失败/成功证据原样保留。未执行与缺证不能升级为 PASS。

## B42 CP0：机制证据 / 模型行为证据冻结（2026-10-27）

- **两类结果不得互相代签**：机制证据由确定性 provider/runner 证明计划、工具、观察、状态、持久化、恢复、页面操作与采纳边界；模型行为证据只由真实 provider 的自然输入运行证明模型自主求证/使用观察/承认未知。确定性/stub 批次的 `model_behavior` 只能是 `not_applicable`；HTTP 200、局部证据、单次运行、supplied refs、工具日志不得写成模型语义 PASS。
- **冻结参数**：自然输入措辞、provider/model/参数/actual_model、独立重复（关键缺事实场景 ≥2 次且全过）、未参与调词的保留措辞、失败分母（timeout/格式失败入分母）、禁答集、凭据 blocked（永不 PASS）、失败证据只读保留。完整契约见 [B42](../../tasks/slices/B42-model-behavior-evidence-tier.md) §6。
- **2026-12-06 收敛**：退役 B42 独立证据链归一化、原生运行证据重扫、release 分层汇总、通用 tier 批量调度及旧 `evidence-schema.json`，以及通用 Verdict 体系。现役使用真实场景 driver/verifier、原始证据、直接原生 summary 与按任务冻结的实际批次；历史原件保留，不再维护通用二次报告或双轨格式。
- 实模前冻结输入、独立重复、保留措辞、失败分母及必要证据范围；缺凭据/缺证/未执行不得 PASS。runner 成功但缺独立实模行为证据，`quality_accept.sh` 仍返回 `67`，不自动签收。
- 求证链实际检查继续按 B39/B42 原业务判据：used refs 只从同次实际请求及其实际观察取信，supplied 不等于 used，缺失按 unknown，时序不能代替包含证据，错误/过期观察不授信；实际失败、身份冲突、越权和重复副作用必须拒绝，scoped 不代签完整矩阵。复用现有 AU15/B71 真实证据核验及独立审阅，未闭合义务仍在原任务，不以报告退役销账。
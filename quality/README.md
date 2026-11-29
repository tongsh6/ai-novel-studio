# Quality Operating System

## 模型交互设计候选验证入口

[场景验收目录](acceptance/README.md) → [固定输入索引](acceptance/fixtures/README.md) → [VS-00M 合成样例](acceptance/fixtures/model-interaction/README.md)，由 [离线脚本](../scripts/model_contracts/model_interaction/README.md) 消费。其结果是设计样例自洽性，不是产品验收；报告只进 `artifacts/`。

本目录是 AI Novel Studio 的质量体系总入口，用来把设计、架构、运行时不变量、场景化验收和证据归档串成一条可审计链路。

测试环境与 fixture 的统一责任契约见[质量门禁护栏 §2.5](../docs/engineering/quality-gates.md)，审查事实与迁移计划归 [B84](../tasks/slices/B84-web-slow-tests-and-arch-debt.md)。继续复用现有测试框架、`test_env.sh`、Case/Sandbox、场景 runner 和本目录的 gate/manifest；本索引不复制实施状态。

## 目录关系

- `docs/engineering/` 保存工程原则、红线和解释性规范。
- `tasks/slices/` 保存承重 slice 的任务执行记录和完成状态。
- `scripts/` 保存可执行验证脚本。
- `quality/acceptance/` 保存场景化验收 manifest、分层和证据契约。
- `quality/module-size-baseline.json` 是历史规模比较基线（观察记录 + 已有聚合说明），由 `scripts/check_module_size.mjs` 读写，规则见 `docs/coding-standards/03-module-boundaries.md` §3.2。
- `artifacts/` 保存本地或 CI 运行产物，不应作为源码提交。
- `reports/` 保存少量长期处置台账，例如 static scan disposition。

## 五层质量模型

```text
L1 Spec / Design
L2 Architecture Guard
L3 Runtime Invariant
L4 Scenario Acceptance
L5 Evidence / Report
```

| Layer | 目的 | 主要入口 |
|---|---|---|
| L1 Spec / Design | 明确 slice 消费的设计、ADR、schema、状态字段 | `docs/design/`, `docs/engineering/`, `tasks/slices/` |
| L2 Architecture Guard | 保证 umbrella 依赖方向、frontend 技术栈、设计追溯，并报告模块规模审查信号 | `mix check`, `scripts/arch_check.exs`, `scripts/frontend_audit.sh`, `scripts/check_design_trace.sh`, `scripts/check_module_size.mjs` |
| L3 Runtime Invariant | 证明运行时 user-facing 创作内容来源真实 | `scripts/scenario_invariants/run_i*.exs` |
| L4 Scenario Acceptance | 由外部自动化驱动真实 browser/Tauri 页面完成用户场景 | `scripts/quality_accept.sh`, `scripts/slice_verify.sh`, `scripts/tauri_slice_verify.sh` |
| L5 Evidence / Report | 归档截图、WebSocket 帧、JSONL、summary 和长期处置记录 | `artifacts/`, `quality/reports/`, `reports/static-scan/dispositions.json` |

## 模块规模观察与职责审查

唯一判据见 `docs/coding-standards/03-module-boundaries.md` §3.2：行数与明显增长是观察信号，职责与变更理由才是治理依据。

```bash
node --test scripts/check_module_size.test.mjs && node scripts/check_module_size.mjs --check
```

脚本保留原门槛、历史比较基线和增长公式，输出 REVIEW 信号；`report.json` 的 `module_size_observations` 与实际缺陷 `findings` 分离，`top10.md` 单列职责审查清单。扫描正常完成不代表职责审查通过；相关文件与已纳入当前任务的存量文件必须在现有任务记录中逐项核证。真实工具错误及其它架构/静态门禁不变。B78 的存量治理按变更频率、规模和实际职责证据排序，不为行数拆分。

## 本机 Manifest 门禁环境

本机 `/opt/homebrew/bin/python3` 已提供 PyYAML 6.0.3；`/usr/bin/python3` 未提供该模块，不代表本机缺少依赖，也不需要安装。`scripts/quality_manifest_check.sh` 会优先使用 PATH 中的 `python3`，并在必要时复用上述 Homebrew 解释器。本机直接运行：

```bash
bash scripts/quality_manifest_check.sh
```

门禁必须由标准 YAML 解析器完成，不得因解释器选择问题改用正则解析。

## 承重 Slice 追踪字段

每个承重 slice 应能追踪：

- 消费的设计、ADR、schema、状态字段。
- 保护的系统不变量。
- 穿过的真实 app 边界。
- 第一个真实消费者。
- 局部测试和运行时不变量。
- 外部自动化驱动真实页面的场景化验收。
- 验收证据路径。
- PR / nightly / release 质量门禁层级。

# scripts/lib/quality/

质量证据地基（B41）的共享 helper。**禁止**在此重新实现 YAML 解析；YAML 语法一律交给 `yaml_bridge.py` 的标准解析器。

直接消费真实场景、批次、任务与原始证据；不再为判定器、解析器或验收工具建立递归测试及专属 fixture。


| 文件 | 角色 |
|---|---|
| `yaml_bridge.py` | 标准 YAML 解析桥：stdin 收 `{root, paths}`，用 PyYAML SafeLoader + 重复键检测解析，输出 JSON `{path, ok, data, error, line}`。唯一 YAML 语法入口。 |
| `manifest.mjs` | 直接发现 `quality/acceptance/scenarios/*.yml`，校验显式 id/status、场景义务及原生 runner 实际列表；无第二份注册表或 driver 路径映射。规则见 [现役验收入口](../../../quality/acceptance/README.md)。 |
| `manifest_cli.mjs` | `validate` / `list` / `field` / `evidence` CLI；统一入口读取场景并核对本次原始证据和真实 Tauri 摘要，缺证返回 67。只验证证据完整性，不替代业务 verifier 或独立实模审读。旧通用 Verdict/调度/聚合器已退役。 |
| `author_behavior_live_cases.mjs` | B71 实模作者行为输入选择器：加载/校验 B70 冻结 corpus（复用 loader/validator），按已批准 pilot 组/目标族/状态/split 选 case 并输出 `expression` 原文+sha+元数据+state/target/oracle/persona 记录；拒绝 expression_frozen=false、未知 case、explore 默认拒绝、未批准 pilot 外输入；不写 corpus、不生成输入。由 `scripts/author_behavior_live_case.mjs`、`authoring_capture_evidence.prepare` 消费。 |

# scripts/lib/quality/

质量证据地基（B41）的共享 helper。**禁止**在此重新实现 YAML 解析；YAML 语法一律交给 `yaml_bridge.py` 的标准解析器。

直接消费真实 registry、批次、任务与原始证据；不再为判定器、解析器或验收工具建立递归测试及专属 fixture。


| 文件 | 角色 |
|---|---|
| `task_done_identity.mjs` | 现 task_done owner 的 Git 可见文件类型/模式/内容身份、基线增量与执行证据绑定；不管理任务状态，不把 Git 指纹冒充全部运行环境。消费者为 `scripts/task_done_check.mjs`；设计见 quality-gates §2.3.1。 |
| `yaml_bridge.py` | 标准 YAML 解析桥：stdin 收 `{root, paths}`，用 PyYAML SafeLoader + 重复键检测解析，输出 JSON `{path, ok, data, error, line}`。唯一 YAML 语法入口。 |
| `manifest.mjs` | manifest 语义校验与查询的唯一实现（规则见 `tasks/slices/B41-quality-evidence-foundation.md` §6）；`loadProject` 是唯一 reader，并把实际目录 manifest 列表与 driver 存在性作为事实挂在 Project 上；`validateProject` 只消费这些事实做纯判定，外部 driver/`tauri --list`/`ci.md` 检查由 `validate()` 编排。被 `quality_manifest_check.sh`（经统一 Node 运行作用域）与 `quality_accept.sh` 消费。 |
| `manifest_cli.mjs` | `validate` / `list` / `ids-by-tier` / `field` / `registry-status` CLI；执行入口通过它读 registry。 |
| `verdict.mjs` | B41 CP4：evidence verdict v2 生成/读取/校验（由 CP4 负责）。 |
| `verdict_cli.mjs` | B41 CP4：verdict 读写 CLI（供 runner/聚合器调用）。 |
| `accept_verdict.mjs` | B41 CP4 真实消费者：`quality_accept.sh` 每次 run 后生成/写入 verdict（确定性 provider pass；真实 provider pass 留 B42；证据缺失降级 evidence_missing；旧 PASS 先归档）。 |
| `author_behavior_observation.mjs` | B73 产品外观察派生：子 turn 关联、TENTATIVE/canon/hash delta、真实章 ref 歧义、negative trap executed/evaluated 与虚构声明检查。 |
| `author_behavior_live_cases.mjs` | B71 实模作者行为输入选择器：加载/校验 B70 冻结 corpus（复用 loader/validator），按已批准 pilot 组/目标族/状态/split 选 case 并输出 `expression` 原文+sha+元数据+state/target/oracle/persona 记录；拒绝 expression_frozen=false、未知 case、explore 默认拒绝、未批准 pilot 外输入；不写 corpus、不生成输入。由 `scripts/author_behavior_live_case.mjs`、`authoring_capture_evidence.prepare` 消费。 |
| `evidence_chain.mjs` | B42 CP2：`quality-evidence-chain/v1` 求证证据链（Base refs / observations / observation→provider call 顺序 / used-unbound-unknown / preparation/stale/replay）归一化、集合校验与历史 artifact 只读读取；被 `release_layer.mjs`、`native_run_manifest.mjs`、`release_layer_cli.mjs` 与测试消费，无独立 CLI。 |
| `native_run_manifest.mjs` | B42 CP3：`quality-native-run/v1` 原生 artifact 目录统一 run manifest（run/final/failure/scoped/checks/termination/native-transport/AX/DB snapshot/生产指纹/identity），final+failure 并存不得只看 final；被 `release_layer_cli.mjs` 消费。 |
| `release_layer.mjs` | B42 CP1：`quality-release-layer/v1` release/release-real-llm 分层结果层（机制/模型行为分离、真实 provider PASS 反假绿、重复/保留措辞/失败分母、空 tier 已知事实、blocked 不得 PASS）。 |
| `release_layer_cli.mjs` | B42 CP1：读 registry + B41 batch + verdict + CP2 证据链 + CP3 原生 run，输出分层结果；空 tier exit 65、跨 tier 合并 exit 66。 |

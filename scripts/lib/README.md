# Script Helper Index

`scripts/lib/` 放多个启动/验收脚本共享的 helper。这里的脚本不应单独作为用户入口；入口脚本应位于 `scripts/` 顶层或对应场景目录。

| 文件 | 角色 |
|---|---|
| `artifact_history.sh` | B84 A4：验收 artifact 固定路径覆盖前把上一批证据归档到同根 `.history/`（`novel_artifact_archive <dir> <root>`）；只接受 root 内路径、不存在时 no-op、移动失败非零，调用方不得静默吞掉。被 `tauri_slice_verify.sh` 复用。 |
| `process_tree.sh` | 进程树终止与清理 helper，被 dev/Tauri 验收及工程作用域复用。进程组查询优先 `ps`，setuid `ps` 被执行环境拒绝/缺失时退化为 `python3 os.getpgid`（非 setuid）；两者都不可用时跳过组信号、只按 `pgrep -P` 收集的子孙回收，安全护栏绝不自杀。 |
| `process_owner_cli.rs` | 复用 Tauri 原生 `process_owner.rs`；Unix 工程 supervisor 使用真实父子关系及独立进程组，Windows 使用 Job Object。已批准 DB run 需先显式 `rustc --edition=2021 scripts/lib/process_owner_cli.rs -o frontend/src-tauri/target/process-owner/novel-process-owner`（Windows 后缀 `.exe`）；不自动构建，不为普通 Unix 无库检查增加该前置。先登记后启动，整树退出后写 drain 回执。Windows DB 授权仍待平台实证。 |
| `process_owner.test.mjs` | 直接验证正式桌面与共享原生进程 primitive 的真实根/子孙进程退出、主动停止及宿主异常退出；不测试测试编排本身。 |
| `test_env.sh` | **测试/验收入口统一运行时前置与 Node 运行作用域入口**（只 source）：`novel_test_db_path` / `novel_test_db_prepare`（仅在批准的 run 中解析/分配并迁移；不接收旧目录或 reset 参数）、`novel_wait_for_http`、`novel_ports_precheck`；`novel_node_test_scope` 薄委托 `test_env.mjs run`，不建库。被 `ai_static_scan.sh`、`tauri_slice_verify.sh`、`quality_manifest_check.sh` 与 CI 复用，消除各入口自带的建库/等待/端口/Node 作用域前置漂移。 |
| `test_env.mjs` | 唯一工程运行 scope：创建或借用、派生实际临时目录及数据库身份、监督进程、收口并写回执。获批准 DB run 使用现有 native supervisor；无法证明归属/退出时保留现场并明确失败。没有 fixture 缓存、输出捕获或平行 runner 体系。 |
| `database_resource.mjs` | B84 CP1–CP5：显式人工授权的有界资源分配、SQLite 文件身份、场景路径绑定、复制一致性和读取约束；所有临时 DB 属于现有 test_env owner，不持久化于 artifacts。 |
| `tauri_dev_config.sh` | 生成 Tauri dev runtime overlay config，避免启动脚本改写 `frontend/src-tauri/tauri.conf.json`。 |
| `tauri_toolchain.sh` | Tauri dev/native build 共享的只读工具链定位：优先保留现有 PATH，缺失时仅把 `CARGO_HOME/bin` 或原始用户 home 的 `.cargo/bin` 前置到本次子进程 PATH；不安装/切换、不读隔离 HOME。被 `scripts/tauri_slice_verify.sh`、`scripts/frontend_audit.sh` 复用。 |
| `b28-chapter-fixture.mjs` | B28 原浏览器与原生验收共用的原始合成正文、旧全文兼容归一及ADR-0029计划/预览字节与实际分段校验；正文仍必须通过真实UI编辑采纳。 |
| `native_ui/` | [外部系统 UI 驱动](native_ui/README.md)：macOS AX/CGEvent 驱动真实 Tauri 窗口（原生验收 harness），含高层工作台动作与等待账；产品不读取。 |
| `native_ui/authoring_r05_evidence.mjs` | R05 原生目标证据判定：章数、质量材料、整章范围、风格全文；消费真实请求、来源及页面事实。 |
| `quality/` | [B41 质量证据地基](quality/README.md)：标准 YAML 解析桥、manifest 语义校验/查询 CLI、反例测试；被 `scripts/quality_manifest_check.sh`、`scripts/quality_accept.sh`、e2e 聚合器消费。 |
| `author_visible/` | 作者可见文本泄漏扫描唯一实现（`leak_scan.mjs`）：读取 `docs/design/schemas/author_visible/display_names.json` 的 forbidden tokens，按「作者可见产品文案 / 模型正文排除 / AX name-description-value 分面」扫描；被 `native_ui/author_visible_check.mjs` 与 node 单测消费。 |

| `native_app_ownership.mjs` | B37原生重开归属清理：精确匹配本批独立可执行路径，清理前复核PID身份，输出退出证据；进程观测统一走 `native_ui/process_observation.mjs`（优先ps，setuid ps被环境拒绝时用pgrep+lsof等价精确归属），cleanup证据含 `process_observation`；由Tauri runner调用。 |

## 工程运行入口

实际工程命令通过既有 `test_env` owner 运行，嵌套入口借用父 scope，不自行创建或删除父资源。纯检查无需数据库，真实有状态验证须消费事前明确批准。

```bash
bash scripts/quality_manifest_check.sh
bash scripts/ai_static_scan.sh --static-only --top 10
```

直接检查真实产品与工程事实；不执行验收器、scope 或 manifest 自测，不为已退役的 fixture 物化机制保留入口。


## quality/（B41 证据基建）

参见 [quality/README](quality/README.md)。现役 manifest 校验、真实场景运行与原始证据完整性直接接线；结果以原生 `summary.json` 和实际执行退出码为准，通用 Verdict 生成/校验/归档体系已退役。

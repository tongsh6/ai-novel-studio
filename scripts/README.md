# scripts/

仅保留开发运行、桌面打包与 Umbrella 架构边界检查所需的最小脚本集合。

| 文件 | 用途 |
|---|---|
| [resources.py](resources.py) | 构建路径准入；按现有任务文档打开、核对、结束机器证据目录（无源码、应用包、依赖副本或新清单） |
| [dev.sh](dev.sh) | 本地一键启动 Phoenix + Vite / Tauri 桌面端 |
| [before-tauri-dev.sh](before-tauri-dev.sh) | `tauri.conf.json` 的 `beforeDevCommand`，启动前端 Vite |
| [build_sidecar.sh](build_sidecar.sh) | 仅正式 Tag CI 的 Tauri beforeBuildCommand 构建 Phoenix sidecar 并打包供 Tauri 嵌入 |
| [arch_check.exs](arch_check.exs) | Umbrella 依赖边界与循环依赖检查（`mix run --no-start scripts/arch_check.exs`） |
| [lib/](lib/README.md) | `dev.sh` 复用的进程树回收与 Tauri 开发配置辅助 |


## 任务证据

按需要执行 `python3 scripts/resources.py open tasks/slices/<task>.md`，返回同一任务目录；不要每轮新建。退出时先把实际结论及需要继续保留的独立原件理由写入原任务，再执行 `python3 scripts/resources.py finish tasks/slices/<task>.md [--keep 相对文件名 ...]`。仅处理该任务范围；无保留项则自动移除空任务目录，根目录为空则回收。入口和提交前的 `check` 拒绝未经允许的构建路径覆盖、非现役 Mix 环境、退役根 target / spike 副本、旧 debug sidecar 与非 CI release 产物、无 owner 或混入可重建环境的证据目录；不会替执行者判定证据业务价值，不拦截任意外部 shell 指令。

# scripts/

仅保留开发运行、桌面打包与 Umbrella 架构边界检查所需的最小脚本集合。

| 文件 | 用途 |
|---|---|
| [dev.sh](dev.sh) | 本地一键启动 Phoenix + Vite / Tauri 桌面端 |
| [before-tauri-dev.sh](before-tauri-dev.sh) | `tauri.conf.json` 的 `beforeDevCommand`，启动前端 Vite |
| [build_sidecar.sh](build_sidecar.sh) | 构建 Phoenix sidecar Mix release 并打包供 Tauri 嵌入 |
| [arch_check.exs](arch_check.exs) | Umbrella 依赖边界与循环依赖检查（`mix run --no-start scripts/arch_check.exs`） |
| [lib/](lib/README.md) | `dev.sh` 复用的进程树回收与 Tauri 开发配置辅助 |

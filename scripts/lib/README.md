# scripts/lib/

`scripts/dev.sh` 直接复用的最小 shell 辅助模块。

| 文件 | 用途 |
|---|---|
| [process_tree.sh](process_tree.sh) | 退出时整组回收 Phoenix / Vite / Tauri 子进程树 |
| [tauri_dev_config.sh](tauri_dev_config.sh) | 为 `dev.sh` 生成临时 Tauri 开发端口配置 |

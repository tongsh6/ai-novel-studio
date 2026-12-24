# Desktop Shell 桌面壳

> **现行校准（B51/SU04，2026-10-31）**：本文 2026-04 草案中的 `:4000`、`externalBin`/Tauri sidecar manager、webview 加载 `http://localhost:4000`、SIGTERM 30s 等**不是当前实现**。当前 as-built：Tauri 内嵌前端静态资源；release sidecar 以 `sidecar.tar.gz` 资源只解包到 `<data_dir>/runtime/sidecar/`（marker 存储实际 archive SHA-256；同内容复用，不同内容用固定 staging 原子激活，失败即时回收；应用数据根 OS 独占锁覆盖副作用与 sidecar 进程生命周期），spawn `bin/sidecar start`，端口 **4658**（`PHOENIX_PORT`），启动后 TCP 就绪探测 15s；退出对独立进程组 TERM→2s→KILL 并 wait。数据目录为 `<app_data_dir>/profiles/<profile>`（或 `NOVEL_DATA_DIR`），secret key 落 `<data_dir>/secret.key`，provider secrets 落 config 目录。细节见 [SU04 slice](../../../tasks/slices/SU04-desktop-sidecar-packaging.md)。
> 现役桌面入口 `src/main.rs` 调用 `app_lib::run()`；Cargo lib 只产出 rlib，不保留当前无移动端消费者的 staticlib、cdylib 与移动入口注解。 本地 Cargo dev/test 采用应用行表级符号、依赖无完整调试符号、关闭 rustc 增量对象缓存；Cargo fingerprint 对未变依赖仍正常复用。正常现役 target 是构建产物，不设任意体积上限、不重复清理。
> 2026-12-24 作者明确：仅正式版本 Tag 触发 CI 打包，普通本地开发和功能验收使用开发模式；安装专项下载正式 CI Release 文件并核对 SHA256SUMS，任务结束回收获准的专项资源。不提供本地打包或手动 CI 打包。

> **B84 CP3 所有权实现校准（2026-12-06，尚待完整跨平台验收）**：sidecar 启动时先登记 owner 再等待端口就绪；Unix 由父生命周期管道驱动 supervisor 清理独立进程组，Windows 以不可继承 Job Object 先分配再启动 payload、整树退出确认及 kill-on-close 管理异常退出。与工程 helper 复用同一原生所有权模块；正式应用不依赖验收专用 env。Mac 无库进程测试已通过，Windows/Linux 实机验证待完成，不能据此签收 release 端到端。

> **2026-12-06 作者最新裁决**：多平台设计保持，非 Mac 实机验证及环境搭建延期；不阻塞当前数据库治理与创作主线推进。未验证的 Windows/Linux 实现和真实发布义务不得标为 PASS，在相应平台发布前重新执行真实验收。既有跨平台设计和 CI 入口不因延期而删除。

> 状态：草案（历史方案；以上校准为当前事实）
>
> 目的：定义阶段 1 单机桌面应用的封装方案——Tauri 2 + Mix Release sidecar 的具体集成。本文档不重复 [`03-backend.md`](./03-backend.md) 的后端栈，只回答"怎么把后端 + 前端 + 数据库打包成一个 macOS / Windows / Linux 桌面应用"。

---

## 1. 选型：Tauri 2

### 1.1 选 Tauri 不选 Electron

| 维度 | Tauri 2 | Electron |
|---|---|---|
| 包体积（仅 shell，未含 sidecar / frontend bundle）| ~5MB | ~80-150MB |
| 包体积（本项目完整安装包）| ~50-60MB（shell + Mix Release + frontend bundle） | ~200-300MB（同等功能）|
| 内存占用 | ~50MB | ~150-300MB |
| 启动时间 | <100ms | ~500ms-1s |
| Webview | 系统原生（macOS WKWebView / Win WebView2 / Linux WebKitGTK） | 内嵌 Chromium |
| 安全模型 | Capability-based + CSP | IPC 自由 |
| Sidecar 支持 | 原生支持外部二进制 sidecar | 需要自实现 |
| 维护方 | Tauri Foundation | OpenJS Foundation |
| Rust 生态 | 一等公民（Rust 写 plugin） | Node 生态 |
| 长期信心 | Tauri 2 (2024 GA) 稳定 | 多年长期项目 |

**Tauri 在本项目的关键优势**：

1. **包体积**：单作者期下载 ~40MB 总包 vs ~200MB 是用户体验差异
2. **Sidecar**：Tauri 原生支持启动外部二进制（Mix Release），不需要自己写 process 管理
3. **安全模型**：Capability allowlist 可以严格限制前端能做的事，符合 [`../foundation/10-security-and-budget.md`](../foundation/10-security-and-budget.md) 安全要求
4. **多平台一致性**：用系统 Webview 而非 Chromium，跨 macOS/Win/Linux 行为一致

---

## 2. 单机部署架构

```mermaid
flowchart TB
    OS[OS Process]
    
    subgraph Tauri["Tauri 2 主进程 (Rust)"]
        Webview[Native Webview]
        TauriCore[Tauri Runtime]
        SidecarMgr[Sidecar Manager]
    end
    
    subgraph FE["Frontend (in Webview)"]
        React[React/TS App]
    end
    
    subgraph Sidecar["Mix Release Sidecar (子进程)"]
        BEAM[Erlang VM]
        Phoenix[Phoenix Endpoint :4000]
        Ecto[Ecto + SQLite]
        OTP[OTP Supervision Tree]
    end
    
    SQLite[(SQLite 数据库<br/>~/.local/share/ai-novel-studio/db.sqlite3)]
    Config[(config.toml<br/>~/.config/ai-novel-studio/)]
    
    OS --> Tauri
    Tauri --> Webview
    Webview --> React
    
    Tauri --> SidecarMgr
    SidecarMgr -->|spawn / kill| Sidecar
    
    React -->|HTTP/WS via localhost| Phoenix
    Phoenix --> OTP
    OTP --> Ecto
    Ecto --> SQLite
    
    Tauri -.read.-> Config
    Sidecar -.read.-> Config
```

**关键点**：

1. Tauri 是主进程，启动后立即显示 splash screen
2. Tauri 通过 sidecar manager 启动 Mix Release 二进制
3. Mix Release 启动后绑定 `localhost:4000`
4. Tauri webview 加载 `http://localhost:4000` 或 `tauri://localhost`
5. SQLite 文件位于 OS 标准用户数据目录
6. Tauri 退出时优雅关闭 sidecar（SIGTERM → 30s timeout → SIGKILL）

---

## 3. 启动流程

```mermaid
sequenceDiagram
    participant User
    participant Tauri
    participant Splash
    participant Sidecar
    participant Phoenix
    participant Webview
    
    User->>Tauri: 双击应用图标
    Tauri->>Splash: 显示 splash screen
    Note over Splash: "正在启动 AI 引擎..."
    
    Tauri->>Sidecar: spawn Mix Release 二进制
    activate Sidecar
    Sidecar->>Sidecar: BEAM VM 启动
    Sidecar->>Sidecar: OTP supervision tree 启动
    Sidecar->>Phoenix: bind :4000
    
    loop Health check (interval 200ms, timeout 10s)
        Tauri->>Phoenix: GET /health
        Phoenix-->>Tauri: 503 (still starting)
    end
    
    Phoenix-->>Tauri: 200 OK
    Tauri->>Splash: 关闭 splash
    Tauri->>Webview: 加载主界面
    Webview->>Phoenix: 建立 Channel 连接
    
    User->>Webview: 开始使用
```

**用户感知时序**：

| 时刻 | 用户看到 |
|---|---|
| 0ms | 双击图标 |
| 100-200ms | Splash 显示 "AI Novel Studio" + loading 动画 |
| 1-2s | Splash 显示 "正在初始化数据库..." |
| 2-3s | Splash 关闭，主界面出现 |
| 3s+ | 完全可交互 |

---

## 4. Tauri 配置

### 4.1 `tauri.conf.json` 关键配置

```json
{
  "$schema": "../node_modules/@tauri-apps/cli/schema.json",
  "productName": "AI Novel Studio",
  "version": "0.1.0",
  "identifier": "com.ai-novel-studio.app",
  
  "build": {
    "frontendDist": "../frontend/dist",
    "devUrl": "http://localhost:5173",
    "beforeDevCommand": "pnpm --filter frontend dev",
    "beforeBuildCommand": "pnpm --filter frontend build"
  },
  
  "app": {
    "windows": [
      {
        "title": "AI Novel Studio",
        "width": 1280,
        "height": 800,
        "resizable": true,
        "fullscreen": false,
        "center": true
      }
    ],
    "security": {
      "csp": "default-src 'self'; img-src 'self' data:; connect-src 'self' http://localhost:4657 http://127.0.0.1:4657 ws://localhost:4657 ws://127.0.0.1:4657 http://localhost:4658 http://127.0.0.1:4658 ws://localhost:4658 ws://127.0.0.1:4658",
      "capabilities": ["main-capability"]
    }
  },
  
  "bundle": {
    "active": true,
    "targets": ["app", "dmg", "msi", "deb", "appimage"],
    "icon": ["icons/32x32.png", "icons/128x128.png", "icons/icon.ico"],
    "externalBin": ["binaries/novel-studio-sidecar"],
    "resources": ["migrations/*"]
  }
}
```

### 4.2 Sidecar 启动（`src-tauri/src/main.rs`）

```rust
use tauri::{Manager, RunEvent, WindowEvent};
use tauri_plugin_shell::process::CommandEvent;
use tauri_plugin_shell::ShellExt;

fn main() {
  tauri::Builder::default()
    .plugin(tauri_plugin_shell::init())
    .setup(|app| {
      // Spawn Mix Release sidecar
      let sidecar_command = app
        .shell()
        .sidecar("novel-studio-sidecar")
        .expect("failed to find sidecar binary");
      
      let (mut rx, child) = sidecar_command
        .spawn()
        .expect("failed to spawn sidecar");
      
      // Save child handle for graceful shutdown
      app.manage(SidecarHandle(child));
      
      // Stream sidecar logs to Tauri stderr
      tauri::async_runtime::spawn(async move {
        while let Some(event) = rx.recv().await {
          if let CommandEvent::Stderr(line) = event {
            eprintln!("[sidecar] {}", String::from_utf8_lossy(&line));
          }
        }
      });
      
      // Health check loop
      let app_handle = app.handle().clone();
      tauri::async_runtime::spawn(async move {
        wait_for_sidecar_ready().await;
        // Close splash window, show main window
        if let Some(splash) = app_handle.get_webview_window("splash") {
          splash.close().unwrap();
        }
        if let Some(main) = app_handle.get_webview_window("main") {
          main.show().unwrap();
        }
      });
      
      Ok(())
    })
    .build(tauri::generate_context!())
    .expect("error while running tauri application")
    .run(|app_handle, event| {
      // Graceful shutdown
      if let RunEvent::ExitRequested { .. } = event {
        if let Some(handle) = app_handle.try_state::<SidecarHandle>() {
          // Send SIGTERM to sidecar (Erlang :init.stop())
          let _ = handle.0.kill();
        }
      }
    });
}

struct SidecarHandle(tauri_plugin_shell::process::CommandChild);
```

### 4.3 Sidecar Mix Release 配置（`mix.exs`）

```elixir
def project do
  [
    app: :ai_novel_studio,
    version: "0.1.0",
    elixir: "~> 1.17",
    releases: [
      sidecar: [
        applications: [ai_novel_studio: :permanent],
        steps: [:assemble, :tar],
        include_erts: true,
        include_executables_for: [:unix, :windows]
      ]
    ]
  ]
end
```

构建命令：

```bash
MIX_ENV=prod mix release sidecar
# 产出 _build/prod/rel/sidecar/bin/sidecar
# 复制到 src-tauri/binaries/novel-studio-sidecar-<arch>
```

---

## 5. IPC 协议

Tauri ↔ Sidecar 之间通过两条通道：

### 5.1 HTTP/WebSocket（业务流量）

- 前端 → Phoenix `:4000`：常规 REST + WebSocket
- 没有特殊 IPC，就是 localhost HTTP

### 5.2 Tauri Command（系统级操作）

**作品封面（B101，2026-12-13）。** [原生选图](../../../frontend/src-tauri/src/lib.rs)通过现有 dialog 插件由用户在系统选择器指定一张 PNG、JPEG 或 WebP，返回原件字节，取消返回空值。单张上限 5 MiB，编码后适配现有工作台消息容量。命令不接收任意文件路径。前端在本地核对可解码和预览，保存时才发给本机后端。应用校验类型、大小和版本，原件随作品存储。CSP 仅在图片源允许本地 data URL，其他来源沿原约束。创作请求、作品列表及普通档案查询不携带封面字节。

部分操作前端不通过 Phoenix，直接调 Tauri Rust：

- 文件系统访问（导出小说为 `.docx` / `.epub`）
- 系统通知（章节完成通知）
- 打开外部链接
- 应用更新检查

```rust
#[tauri::command]
fn export_novel(work_id: String, format: String) -> Result<String, String> {
  // 调用 sidecar 取小说内容 + 用 Rust 库生成文件
}
```

```ts
// Frontend
import { invoke } from "@tauri-apps/api/core";
const path = await invoke("export_novel", { workId, format: "docx" });
```

---

## 6. 用户数据存储位置

| 平台 | 路径 |
|---|---|
| macOS | `~/Library/Application Support/com.ai-novel-studio.app/` |
| Windows | `%APPDATA%/com.ai-novel-studio.app/` |
| Linux | `~/.local/share/com.ai-novel-studio.app/` |

桌面偏好（如当前模型供应商、最近打开作品、助手显示名、模型上下文窗口）按 `AI_NOVEL_DESKTOP_PROFILE`
隔离到 `<data dir>/profiles/<profile>/preferences.json`。用户可在该文件里配置
`context_windows`（provider → window tokens，例如 `{"strata": 524288}`）：Tauri 启动
sidecar 时读取并注入 `NOVEL_CONTEXT_WINDOW_OVERRIDES`，作为安全点自动维护的压力阈值
窗口；未配置的 provider 仍用代码默认表（保守窗口）。该字段属用户系统配置，不写死在
代码里；用户设置入口及运行/保存边界见 §6.1，实施状态见 B85。脚本默认 profile：
`dev.sh` → `dev`，`stage.sh` → `stage`，`tauri_slice_verify.sh` → `slice-verify`。
生产 release 未指定 profile 时使用 `<data dir>/preferences.json`。

### 6.1 窗口配置的运行事实与保存边界（B85，责任设计，布局待视觉冻结）

当前生效窗口与来源必须由当前 backend 的 ContextPressure 唯一解析器产生，经既有 Application/provider options 读路径提供；默认表是保守运行策略，不是模型最大能力，Rust/TS 不复制默认。读取失败为未知，不以偏好或代码猜值。已保存覆盖仅代表当前 profile 的下次启动输入；二者需要分别展示，不能保存即改写当前生效状态。

既有 provider/options 中每项追加 `context_window: {effective_tokens, default_tokens, source}`；source 只取 `runtime_override` 或 `conservative_default`，default_tokens 来自同一保守解析表，非模型能力上限。缺覆盖键才采用默认，已存在但为0/负数/小数/字符串/false/null的内部覆盖不是合法窗口：该provider返回 `context_window:null`，其他provider继续可读；整份运行覆盖配置结构损坏时全部窗口未知。内部维护的window/1复用同一解析并明确报错，不让非法数值进入压力计算；这显式收紧原false/null被`||`吞成默认的异常配置路径，正常环境解析的正整数链与维护阈值不变。列表仅来自现registry，内部未知provider的保守兜底不授予UI配置资格。该只读响应不含已保存偏好，不触发生效、重启或写入动作。

Preferences 仍是唯一桌面偏好 owner，新增有界命令只 patch 合法 provider 的窗口或删除覆盖，不开放通用偏好写入。现应用进程内全部 Preferences 命令共享串行读取最新文件再合并的边界（不保证任意外部编辑或多个同 profile 进程的竞争），避免窗口与 endpoint 等并发保存互相覆盖；不修改密钥/其他 provider。值遵循现有正整数窗口与 u32 存储约束，未知 provider 拒绝。无 Tauri 的浏览器不模拟本地保存。 同一 owner 内以同目录临时文件完整写入后原子替换，失败保留旧文件；串行边界覆盖最近作品、助手显示名、模型供应商及窗口的全部写者，不借用投递 outbox 锁。现 serde 结构未保留未知字段，不能直接反序列化后重写丢弃用户扩展字段；有界 patch 须保留未触及 JSON 字段（包括嵌套模型配置），解析损坏则拒绝写入，不将其当默认覆盖。

保存不热更新、不自动重启；release sidecar 新启动才消费偏好，debug 外接 backend 不冒充已应用桌面偏好。空覆盖意味着删除桌面覆盖，不保证继承环境也为空：当前来源只反映 backend 实际解析的 override 或默认，不把 override 推定来自桌面偏好；debug 外接服务文案须说明已保存供桌面 sidecar 下次启动、当前服务不会随此更新。profile 沿用启动环境确定，不新增运行中 profile 切换或 backend 身份协议；provider 切换/弹窗关闭后的迟到读取不得串值。重启失败不能把已保存值冒充当前值，多实例 sidecar readiness 仍属 B88，不由本批宣称解决。验收应在隔离 profile 实际退出/新启动后核 env、应用解析与页面一致，且 dev/stage/slice-verify/无 profile release 互不污染。

存储内容：

```
<data dir>/
├── profiles/
│   ├── dev/preferences.json     # 开发桌面偏好
│   ├── stage/preferences.json   # 预发布桌面偏好
│   └── slice-verify/...         # 外部验收隔离偏好
├── db.sqlite3                # 主数据库
├── db.sqlite3-wal            # WAL 文件
├── db.sqlite3-shm
├── attachments/              # 用户上传的 style sample 等
├── exports/                  # 导出的小说文件
└── cache/
    └── llm/                  # LLM 响应缓存（可选）
```

配置文件：

```
<config dir>/
├── config.toml               # 用户偏好
├── provider-secrets.json     # LLM API keys（本地文件，unix 0600 明文；见 SU-01）
└── logs/                     # JSONL 日志（轮转）
```

---

## 7. 安装包构建

### 7.1 macOS

- 格式：`.dmg`（双击拖拽安装）+ `.app`（标准 bundle）
- 签名：Apple Developer ID（codesign）
- 公证：notarize（避免 Gatekeeper 警告）
- Universal binary（Intel + Apple Silicon）

### 7.2 Windows

- 格式：`.msi`（标准）+ `.exe`（NSIS）
- 签名：EV / OV code signing certificate
- WebView2 Runtime：作为依赖，安装包检测+ 提示安装

### 7.3 Linux

- 格式：`.deb`（Debian/Ubuntu）+ `.AppImage`（universal）+ `.rpm`（RHEL，可选）
- WebKitGTK 作为系统依赖

---

## 8. 自动更新

Tauri 2 内置 Updater 插件：

```json
{
  "plugins": {
    "updater": {
      "endpoints": [
        "https://releases.example.com/{{target}}/{{current_version}}"
      ],
      "pubkey": "..."
    }
  }
}
```

- 检查更新：启动时 + 用户手动
- 下载：背景下载新二进制
- 安装：用户确认后重启替换
- 数据库迁移：新版本启动后 `mix ecto.migrate`（自动）

---

## 9. 开发体验

### 9.1 本地开发

```bash
# 一个终端：启动 Elixir backend (dev mode)
cd apps/novel_web
mix phx.server

# 另一个终端：启动 Tauri dev (frontend HMR + sidecar)
pnpm tauri dev
```

Tauri dev 会：

- 启动 Vite dev server (`localhost:5173`)
- 不启动 sidecar（因为已经独立跑了 mix phx.server）
- 加载 webview 指向 `http://localhost:5173`

### 9.2 Mock 模式

为了让前端开发不依赖 backend：

- `VITE_MOCK_BACKEND=true` 启动一个 MSW（Mock Service Worker）拦截 API
- Phoenix Channels 用一个简单 mock socket 实现

---

## 10. 阶段 2 时如何拆掉 Tauri

阶段 2 切到 B/S 时：

1. 不再 build Tauri 包
2. 只 build `frontend/` 为静态资源
3. 部署到 CDN（CloudFront / Cloudflare Pages）
4. Phoenix server 直接监听公网 `:4000`（背后通过 nginx + TLS）
5. 前端代码 100% 不变，只改环境变量 `VITE_API_BASE_URL`

阶段 1 → 阶段 2 切换不影响：

- 业务逻辑（Phoenix 同代码）
- 数据库 schema（Ecto migrate）
- UI（前端代码 100% 共享）
- LLM provider gateway

详见 [`11-deployment.md`](./11-deployment.md)。

---

## 11. 当前 TBD

- 自动更新签名密钥管理
- macOS Apple Developer ID 申请流程（需要个人或公司账户）
- Windows EV 证书购买
- 分平台 CI/CD（GitHub Actions matrix build）

> LLM API key 的存储已决策：本机单用户阶段用本地 `provider-secrets.json`（unix 0600 明文），不使用 OS Keychain/Stronghold。决策与威胁模型见 `docs/design/acceptance/system/SU-01-model-provider.md` 的 2026-06-22 对账结论。

以上在 Phase 0 末期 / 阶段 1 中期处理，不阻塞早期开发。

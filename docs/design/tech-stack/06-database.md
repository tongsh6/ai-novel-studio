# Database 持久化策略

> 状态：草案
>
> 目的：定义 SQLite ↔ PostgreSQL 切换策略、Ecto schema 纪律、revision audit、migration 流程。本文档落地 [`../foundation/00e-architecture.md`](../foundation/00e-architecture.md) 的数据面 + [`../foundation/30-contract-glossary.md`](../foundation/30-contract-glossary.md) §2 revision 一致性约束。

---

## 1. 总览

```yaml
orm:             Ecto 3.x
adapter_alpha:   ecto_sqlite3 (Stage 1: 单机)
adapter_beta:    postgrex (Stage 2: B/S)
migration:       Ecto.Migration（手写, 不依赖 codegen）
revision_audit:  source_revision_ref + StateTrace  # 当前权威；PaperTrail 已按 ADR-0032 逻辑退役，versions 表仅历史痕迹。
schema_source:   当前 Ecto Schema + 唯一空库初始化 migration（ADR-0037 当前裁决）
work_scope:      work_id（现役作品身份；旧 workspace_id 退役）
event_emit:      after_commit hook → Phoenix.PubSub
backup:          阶段 1 SQLite 文件备份；阶段 2 pg_dump
```

---

## 1.1 当前阶段数据库资源契约（2026-12-05 作者批准 B84 CP1–CP5）
**2026-12-23 当前物理基线以 [持久化 README](../../../apps/novel_persistence/README.md) 及 ADR-0037 为准。** 下文 §3–§5 中旧多租户 workspace、paper_trail、旧生成 schema 示例是历史设计，不得据此新增旧字段、旧表或兼容迁移。当前 Dev/Stage 真实库保留原件、另存后按明确裁决重建；未实际重建前不能启动新基线自动迁移。

当前阶段只使用 SQLite。常驻开发库固定为项目根 `priv/ai_novel_studio_dev.db`；正式用户库由 Tauri 的用户数据目录确定，首次初始化必须是作者主动确认；历史 stage 数据保留但不是普通 prod/development 的默认库。研发、测试、验收无独立资源授权不得创建、复制、恢复或重建库。2026-12-15 作者确认根目录 mix test 默认以手动 Sandbox 借用已存在且迁移匹配的开发库，真实独立提交另验。显式临时模式只消费当前有效 owned run 中已批准且已分配的绝对物理路径 `NOVEL_DB_PATH`，不从 PID、cwd、artifact、partition 或旧目录变量派生；无库的纯检查不启动 Repo。普通连接只允许打开既有文件，SQLite 使用 mode=rw 禁止缺失文件的隐式创建；Repo 的物理路径与连接 URI 由同一契约绑定。生产/开发不可作为破坏性测试资源。

复用 test_env 的 run owner。授权在独立、明确的人工交互入口申请，列出本轮命令、用途、最大新建次数、受限目录、退出回收；普通脚本/CI 和子进程不自行授权，不以环境变量作为许可。每次新的库或副本消耗当前有限授权，owner 收口时回收主库及 sidecar；借用方不删除持久数据，失败与取消同样释放。授权和证据使用小型非 DB 记录，不引入管理服务、全局池或永久注册表。工具/OS 同权限任意命令不是应用内安全沙箱，外部创建仍受作者审批与执行权限约束。正式用户首次主动初始化与研发授权分离。历史验收仅保存非 DB 证据；旧库路径缺失不能自动复建或代签。B84 负责实施及独立正反例，未实际验证的环节不签收。

### 1.2 跨平台边界（作者明确裁决）

本应用目标平台是 macOS、Windows、Linux。产品数据库契约不能由当前 Mac 验收工具反推。正式用户路径由 Tauri 平台 API 决定，研发路径以项目根为锚，临时路径由系统临时目录及当前 run owner 决定；不能硬编码 HOME、Library 或 /tmp。物理路径与 SQLite URI 分开处理，Windows 本地盘符保留 C:/... 形式；中文和空格保留。当前 SQLite WAL/Exqlite 目录解析契约明确拒绝 UNC、非绝对路径、URI 分隔符及不支持的设备路径，不静默切换到其它数据库；这是当前支持边界，不宣称所有文件系统位置已支持。用户目录重定向至网络盘等情况仍需真实平台核定。

生命周期目标在三平台一致：拥有者先结束子进程、关闭连接，再释放本轮独立数据库及同源 sidecar。Unix 现有 process group 与回收核验应继续复用；Windows 必须补齐原生进程树所有权及异常退出回收（优先评估 Windows Job Object，不按进程名清理、不将直接 child.kill 当成整树结束）。在 Windows 工程 owner 未实现前拒绝其建库授权，而非让资源泄露后再清理；这不代表正式应用仅支持 Mac。现有 Windows 正式 sidecar 整树退出也是待核义务。三平台路径纯测试接入既有 CI matrix，分别记录真实平台执行结果；Mac 运行 Windows 路径字符串用例不能代签 Windows 运行验收。

### 1.3 CP3 进程所有权实现边界（2026-12-06）

复用现有 test_env 资源 owner、Unix process group 与桌面 sidecar 生命周期；不引入数据库专用进程管理器。Windows 原生适配以不可继承的 Job Object 句柄拥有整树，先创建空 job、登记受阻塞的 bootstrap，再放行真正程序；任何分配/登记失败都不能放行 payload。正常完成及主动停止均须确认 job active processes=0，kill-on-close 是宿主异常退出时的兜底而不是正常清理成功的证据。Unix 收尾必须检查整组而非只等待组长；平台适配统一返回实际清理结果。正式应用不读取验收运行身份改变产品行为；工程隔离由外部 owner 负责。进程所有权与数据库创建授权是独立前置条件，Windows 无库运行验证通过前仍拒绝工程建库；不使用平台不支持作为自动降级理由。

**2026-12-06 作者最新范围裁决**：当前研发阶段只要求确定三平台统一数据库与资源所有权设计；Windows/Linux 实机验收、运行环境搭建及其平台专属补证延期，不作为本轮 B84 数据库治理子范围的关闭前置。保留现有跨平台实现、已有 CI 矩阵及未验证/未闭环事实，禁止将 Mac 证据代签其它平台；Windows 工程建库入口在安全回收证据具备前仍保持关闭。当前只在现有 Mac 主工作树收口数据库治理本身，不为远期平台验收扩大架构或新增环境；未来发布对应平台之前再完成真实平台验收。

**2026-12-06 对话授权执行收口**：真实作者许可可来自维护者终端或事前明确的对话决策。对话执行器仅在真实获得该次具体批准后，把原决策引用、实际答复和完整命令、用途、来源、数量上限、受限父目录交给外层 test_env；按同一现有 grant/claim/owner 机制核对和收口，归档只保留非 DB 决策与消费事实。对话授权记录属于调用方据实证明，不是脚本能够验证的 ChatGPT 签名或身份令牌；不存在可信令牌时不得声称防同 UID 恶意伪造。普通 CI、子任务、环境变量、通用继续指令均不构成授权，不能由 AI 自行虚构记录、重复使用已消费的对话授权或扩展批准计划。无此记录仍采用真实终端确认；不另建审批服务或长期资源表。

**2026-12-06 最终 Review 收敛**：对话批准记录同时绑定一次全新、独立的非 DB 证据归档目录，外层 owner 在放行前原子预留证据位置；同一计划和证据位置不能重复准入，失败/取消也不自动恢复额度。该回执边界不把普通调用方的自述变成可信身份令牌。旧 stage 启动、历史整库回放和固定冻结库重建入口均退役，不提供兼容路径或默认源。真实业务恢复使用同一获批 run 资源；新完整副本必须明确当前来源与 SHA、归属和范围。历史证据及业务义务不因执行路径删除而被改写。

## 2. 阶段切换策略

### 2.1 Ecto Adapter 切换

`config/config.exs` 不直接绑定 adapter，由 `runtime.exs` 决定：

```elixir
# config/runtime.exs
config :ai_novel_studio, AINovelStudio.Repo,
  adapter:
    case System.get_env("DB_TYPE", "sqlite") do
      "sqlite" -> Ecto.Adapters.SQLite3
      "postgres" -> Ecto.Adapters.Postgres
    end,
  database: System.get_env("DB_PATH", default_db_path()),
  pool_size: String.to_integer(System.get_env("POOL_SIZE", "5"))
```

阶段切换：

- 阶段 1：`DB_TYPE=sqlite DB_PATH=~/.local/share/.../db.sqlite3`
- 阶段 2：`DB_TYPE=postgres DATABASE_URL=postgres://...`

**业务代码 0 改动**。

### 2.2 PG-specific 特性的 capability detection

某些特性 SQLite 不支持，要 capability detection：

| 特性 | SQLite | PostgreSQL | 处理 |
|---|---|---|---|
| `LISTEN/NOTIFY` | ❌ | ✅ | 抽象到 `EventBus.Adapter`，SQLite 用进程内 PubSub，PG 用 LISTEN/NOTIFY |
| Full-text search | FTS5 | tsvector | 抽象到 `Search.Adapter`，两边语法不同 |
| JSON 操作 | json1 ext | jsonb 原生 | Ecto 提供 `fragment/1` 跨方言 |
| Window functions | 部分支持 | 完整支持 | 阶段 2 用到时再考虑 |
| Array 类型 | ❌ | ✅ | 用 jsonb 数组替代（两边都支持） |

**纪律**：

- 业务代码不直接调 PG 特性
- 跨方言差异统一封装到 `AINovelStudio.Persistence.Adapter`
- 各 adapter 实现 capability check

---

## 3. Schema 设计纪律

### 3.1 必须字段

所有可演化对象表（Domain Object / Continuity / Style / TurnResult）必须有：

```elixir
schema "some_object" do
  field :workspace_id, :binary_id        # 多租户
  field :author_id, :binary_id           # 创建者
  field :revision_id, :integer           # 版本号（paper_trail 管理）
  field :status, Ecto.Enum, values: [...] # 状态机
  
  # business fields ...
  
  timestamps(type: :utc_datetime_usec)   # inserted_at + updated_at
end
```

> **关于 `:binary_id` 在 SQLite 上的存储**：SQLite 没有原生 UUID 类型，`ecto_sqlite3` 默认把 `:binary_id` 序列化为 TEXT（字符串 UUID）。这与 PostgreSQL 的 `uuid` 二进制类型在 ① join 性能 ② 字节序 ③ 迁移工具行为上有差异。Phase 0 第 2 周建立 Ecto 骨架时必须实测一次 round-trip（写入 SQLite → 导出 → 写入 PostgreSQL → 校验 ID 一致），结果记录到本节。

`source_revision_refs` 这种"派生关系"用专门表表达：

```elixir
schema "source_revision_refs" do
  belongs_to :source_object, :binary_id   # polymorphic via type tag
  field :source_object_type, :string
  field :source_revision_id, :integer
  belongs_to :derived_object, :binary_id
  field :derived_object_type, :string
  field :derived_revision_id, :integer
  
  timestamps()
end
```

### 3.2 Adoption Boundary 表

[`../foundation/00e-architecture.md`](../foundation/00e-architecture.md) §10 反模式 #3："只有 Adoption Boundary 与 Projection Refresher 拥有 `production_write`"。

物理隔离 tentative 与 accepted：

```elixir
# 待采纳（tentative）
schema "tentative_artifacts" do
  field :workspace_id, :binary_id
  field :artifact_type, :string          # "draft" / "summary" / "outline" / etc.
  field :content, :map                   # jsonb / json
  field :revision_base, :integer         # 基于哪个 base revision 产出
  field :requires_adoption, :boolean, default: true
  field :adoption_status, Ecto.Enum,
    values: [:proposed, :reviewing, :accepted, :edited_accepted, 
             :rejected, :superseded, :archived]  # ADR-0007 §3
  field :proposed_by_agent_id, :binary_id  # §12 agent_ref
  
  timestamps()
end

# 已采纳的具体 Domain Object（accepted）—— 各对象单独表
schema "drafts" do
  field :workspace_id, :binary_id
  field :work_id, :binary_id
  field :chapter_id, :binary_id
  field :revision_id, :integer
  field :content, :string
  field :status, Ecto.Enum, values: [:active, :archived]
  
  timestamps()
end
```

Adoption boundary 是一个 `Ecto.Multi` 函数：

```elixir
def adopt(workspace_id, tentative_artifact_id) do
  Ecto.Multi.new()
  |> Ecto.Multi.run(:fetch_tentative, fn _, _ ->
    Persistence.get_tentative(workspace_id, tentative_artifact_id)
  end)
  |> Ecto.Multi.run(:check_revision_base, fn _, %{fetch_tentative: t} ->
    Persistence.verify_revision_base(t)  # 检查 base 还是不是最新
  end)
  |> Ecto.Multi.insert(:create_accepted, fn %{fetch_tentative: t} ->
    Domain.Object.from_tentative(t)
  end)
  |> Ecto.Multi.update(:mark_adopted, fn %{fetch_tentative: t} ->
    Tentative.changeset(t, %{adoption_status: :accepted})
  end)
  |> Ecto.Multi.run(:emit_event, fn _, %{create_accepted: obj} ->
    Phoenix.PubSub.broadcast(
      AINovelStudio.PubSub,
      "workspace:#{workspace_id}:accepted_changed",
      {:accepted_changed, obj}
    )
    {:ok, :emitted}
  end)
  |> Repo.transaction()
end
```

### 3.3 Reading Projection 单独表

ADR-0011 已冻结：

```elixir
schema "reading_projection_root" do
  field :workspace_id, :binary_id
  field :work_id, :binary_id
  field :status, Ecto.Enum, values: [:fresh, :stale, :rebuilding, :failed]
  field :projected_at, :utc_datetime_usec
  field :source_revision_refs, {:array, :map}  # 派生来源
  
  timestamps()
end

schema "reading_projection_toc" do
  belongs_to :root, ReadingProjectionRoot
  field :work_id, :binary_id
  field :entries, {:array, :map}                # 章节结构投影
  
  timestamps()
end

schema "reading_projection_chapter" do
  belongs_to :root, ReadingProjectionRoot
  field :chapter_id, :binary_id
  field :title, :string
  field :content, :string
  field :word_count, :integer
  
  timestamps()
end

schema "reader_recap" do
  belongs_to :root, ReadingProjectionRoot
  field :scope, :string
  field :content, :string
  field :generated_at, :utc_datetime_usec
  
  timestamps()
end
```

---

## 4. Multi-Tenant 隔离（Workspace）

[`00-overview.md`](./00-overview.md) §1 约束 5："多作者 schema 从 day 1"。

### 4.1 全局 query scope

所有查询自动带 `workspace_id` 过滤：

```elixir
defmodule AINovelStudio.Persistence.Repo do
  use Ecto.Repo,
    otp_app: :ai_novel_studio,
    adapter: Ecto.Adapters.SQLite3

  # Override prepare_query/3 to enforce workspace scope
  @impl true
  def prepare_query(_operation, query, opts) do
    if opts[:skip_workspace_scope] || opts[:schema_migration] do
      {query, opts}
    else
      workspace_id = opts[:workspace_id] || raise "workspace_id required"
      {Ecto.Query.where(query, [q], q.workspace_id == ^workspace_id), opts}
    end
  end
end
```

业务代码：

```elixir
# 必须传 workspace_id
Drafts.list(workspace_id: ws_id)

# 显式跳过（极少数场景如 admin / migration）
Drafts.list_all(skip_workspace_scope: true)
```

> **设计状态：骨架，Phase 0 第 2 周必须验证以下边界后再固化**：
>
> - `Repo.preload/2` 的关联 query 是否自动透传 opts？已知 Ecto 在某些路径不透传，需要显式补 `where` 或 `Repo.preload(query, in_query_fn)`。
> - `Ecto.Multi` 内嵌查询的 opts 透传范围。
> - 报错信息（"workspace_id required"）的栈追踪是否能定位到业务代码而不是 framework 内部。
>
> 如果以上任一条不满足，回退到"per-workspace dynamic repo（`Ecto.Repo.put_dynamic_repo`）"或"process dictionary + `with_workspace_scope/2` 包装函数"，并在本节追加 ADR 记录决策。

### 4.2 阶段 2 PostgreSQL Row-Level Security（可选）

阶段 2 可考虑用 PG RLS 作 defense-in-depth：

```sql
ALTER TABLE drafts ENABLE ROW LEVEL SECURITY;
CREATE POLICY workspace_isolation ON drafts
  USING (workspace_id = current_setting('app.workspace_id')::uuid);
```

不强制，因为应用层 query scope 已经够。

---

## 5. Migration 纪律

### 5.1 Migration 来源

Migration **手写**，不依赖 codegen：

```bash
mix ecto.gen.migration add_drafts_table
# 编辑 priv/repo/migrations/20260426120000_add_drafts_table.exs
```

每个 migration 必须：

- 同时支持 SQLite 和 PostgreSQL（用 `Ecto.Migration` 提供的方言中立 API）
- 含 `up/0` 和 `down/0`（双向迁移）
- 测试在两个 adapter 上都跑通

### 5.2 规则

- **加字段**：默认允许（NULL 或有 default）
- **改字段类型**：必须双步（先加新列 + dual-write + 切流量 + 删旧列）
- **删字段**：先 deprecation 一个版本，再删
- **改字段名**：用 `rename`，但 SQLite 老版本不支持，必须先 `add` 新列 + 复制数据 + 删旧列
- **加索引**：CONCURRENTLY（PG）/ 后台（SQLite）

### 5.3 Schema migration 跨 adapter

某些 SQL 在两个 adapter 不同：

```elixir
def change do
  # 中立写法
  create table(:drafts, primary_key: false) do
    add :id, :binary_id, primary_key: true
    add :workspace_id, :binary_id, null: false
    add :content, :text
    timestamps(type: :utc_datetime_usec)
  end
  
  create index(:drafts, [:workspace_id])
  
  # 方言相关：放到 execute/1
  if direction() == :up do
    case repo().__adapter__() do
      Ecto.Adapters.Postgres -> 
        execute("CREATE INDEX drafts_content_fts ON drafts USING GIN (to_tsvector('simple', content))")
      Ecto.Adapters.SQLite3 ->
        execute("CREATE VIRTUAL TABLE drafts_fts USING fts5(content, content=drafts)")
    end
  end
end
```

---

## 6. paper_trail Revision Audit（历史方案；ADR-0032 已逻辑退役）

> **现行（2026-10-31）**：PaperTrail 依赖/配置/产品测试已移除，`source_revision_ref + StateTrace` 为唯一修订权威；`versions` 表/migration 保留为历史 schema 痕迹，不参与生产，物理删除另授权。以下为历史选型/兼容性记录，不构成当前实现要求。

### 6.1 启用

```elixir
defmodule AINovelStudio.Domain.Drafts do
  use PaperTrail.Schema
  
  schema "drafts" do
    field :workspace_id, :binary_id
    field :content, :text
    # ...
    timestamps()
  end
  
  def changeset(struct, params) do
    struct
    |> cast(params, [:workspace_id, :content])
    |> validate_required([:workspace_id, :content])
  end
end

# Versions table（自动创建）
schema "versions" do
  field :event, :string                # "insert" / "update" / "delete"
  field :item_type, :string            # "Draft"
  field :item_id, :binary_id
  field :item_changes, :map            # jsonb 增量
  field :originator_id, :binary_id     # author_id
  field :origin, :string               # "intent.DRAFT_SCENE" 等
  field :meta, :map
  
  timestamps(updated_at: false)
end
```

### 6.2 写入

```elixir
# 替代 Repo.insert
{:ok, %{model: draft, version: version}} = 
  PaperTrail.insert(changeset, originator: %User{id: author_id}, origin: "intent.DRAFT_SCENE")

# version 自动写入 versions 表
```

### 6.3 与 ADR-0001 source_revision_refs 的关系

> 实测：`paper_trail.versions.id` 是单调递增的 BIGSERIAL/INTEGER，可直接写入 `source_revision_refs.source_revision_id (BIGINT)`。详见 [`verification/paper-trail-ecto-compatibility.md`](./verification/paper-trail-ecto-compatibility.md) §6.2，实测脚本同时在 SQLite 与 PostgreSQL 各跑过 4 条 versions（insert / update / update / delete）。

```elixir
%{
  source_object_type: "draft",
  source_object_id: draft.id,
  source_revision_id: version.id    # paper_trail 的 version.id（BIGINT，单调递增）
}
```

### 6.4 关于 `item_id` 类型与 `:binary_id` 的开放项

§6.1 示例中 `item_id` 写为 `:binary_id`；这只在 paper_trail 显式配置 `config :paper_trail, item_type: Ecto.UUID, originator_type: Ecto.UUID` 且 source schema 使用 binary_id PK 时成立。本仓 spike 验证的是默认 `item_type: :integer + 自增 PK` 组合（业务表 PK 也是 integer）。

Phase 0 必须把这件事补完：

1. 决定 v2 contract 的 ID 策略：业务表整体走 binary_id（UUID）还是 integer？
2. 若选 binary_id，复跑一次 paper_trail spike 并显式配置 `item_type: Ecto.UUID`，验证：
   - SQLite 下 UUID 字符串落 TEXT 字段后能否回查
   - PostgreSQL 下能否复用原生 `uuid` 类型
   - `versions.item_id` 索引选择性是否仍可接受
3. 把验证结论落回到本节。

在结论补全之前，**示例代码里的 `:binary_id` 仅表达意图，不是已实测约束**。

### 6.5 SQLite 阶段的强约束（实测后追加）

- `pool_size: 1`，否则会触发 "database is locked"。
- `journal_mode: :wal`，避免长写阻塞读。
- 写路径必须经统一 helper（封住 paper_trail 的 `repo.transaction(multi)` vs `PaperTrail.Multi.commit/1` 误用差异）。详见 [`03-backend.md`](./03-backend.md) §2.4。

---

## 7. Event Emission

ADR-0011 §9 要求 emit `accepted_draft_changed` 等事件。

### 7.1 阶段 1：进程内 PubSub

```elixir
defmodule AINovelStudio.Persistence.EventEmitter do
  def emit_after_commit(workspace_id, event_name, payload) do
    Phoenix.PubSub.broadcast(
      AINovelStudio.PubSub,
      "workspace:#{workspace_id}:#{event_name}",
      {event_name, payload}
    )
  end
end

# 集成到 Ecto.Multi
Ecto.Multi.run(:emit, fn _, results ->
  EventEmitter.emit_after_commit(ws_id, "accepted_draft_changed", results.draft)
  {:ok, :emitted}
end)
```

### 7.2 阶段 2：跨节点 PubSub

Distributed Erlang 让 `Phoenix.PubSub` 自动跨节点广播，**业务代码 0 改动**。

但是某些场景要求"持久化事件"（不能因为消费者崩溃丢事件）→ 切换到 PostgreSQL `LISTEN/NOTIFY` 或外部 broker（NATS / Kafka）：

```elixir
# 抽象层
defmodule AINovelStudio.EventBus do
  @callback publish(topic, event) :: :ok | {:error, term}
  @callback subscribe(topic) :: :ok
end

defmodule AINovelStudio.EventBus.PubSub do
  @behaviour AINovelStudio.EventBus
  # uses Phoenix.PubSub
end

defmodule AINovelStudio.EventBus.Postgres do
  @behaviour AINovelStudio.EventBus
  # uses LISTEN/NOTIFY
end
```

---

## 8. 备份与恢复

### 8.1 阶段 1（SQLite）

- 备份：复制 `db.sqlite3` 文件 + WAL 文件
- Tauri 内置功能：用户菜单 → 导出备份 → 选择保存位置
- 自动备份：每天 / 每章生成时自动备份到 `~/Library/.../backups/`

### 8.2 阶段 2（PostgreSQL）

- `pg_dump` 定期全量
- WAL archiving + Point-in-Time Recovery
- 跨 region replication（按需）

---

## 9. 关键查询模式

### 9.1 Reading Projection 查询

```elixir
def get_chapter_for_reading(workspace_id, work_id, chapter_id) do
  Repo.one(
    from c in ReadingProjectionChapter,
      join: r in ReadingProjectionRoot, on: c.root_id == r.id,
      where: r.workspace_id == ^workspace_id 
         and r.work_id == ^work_id
         and c.chapter_id == ^chapter_id
         and r.status == :fresh,
      select: c
  )
end
```

### 9.2 Stale projection 检测

```elixir
def find_stale_projections(workspace_id) do
  # 找出所有 status=stale 且 source revisions 与 accepted 不同步的 projection
  Repo.all(
    from r in ReadingProjectionRoot,
      where: r.workspace_id == ^workspace_id and r.status == :stale,
      preload: [:source_objects]
  )
end
```

### 9.3 Adoption pending list

```elixir
def list_pending_adoptions(workspace_id) do
  Repo.all(
    from t in TentativeArtifact,
      where: t.workspace_id == ^workspace_id 
         and t.requires_adoption == true
         and t.adoption_status in [:proposed, :reviewing],
      order_by: [desc: t.inserted_at]
  )
end
```

---

## 10. 当前 TBD

- 阶段 2 PostgreSQL 主备拓扑（单机 vs 主从 vs Patroni 集群）
- 全文检索方案在 SQLite FTS5 vs PostgreSQL tsvector 的具体差异
- 大文本字段是否需要外部对象存储（章节 > 100KB 时）
- jsonb 字段索引策略（GIN vs 局部索引）
- Migration zero-downtime 策略（阶段 2）

以上 TBD 在阶段 2 触发时再决策。

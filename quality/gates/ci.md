# CI Gates

CI 分为 PR Blocking、Nightly、Release Candidate 三层。按实际资源需求分离独立检查与有状态集成门禁；桌面原生及真实模型验收按已注册场景执行，不恢复历史 Stage 运行机制。

## PR Blocking

2026-12-06 B84 方案 B/C1：实际工作流以 `.github/workflows/ci.yml` 为准，独立源码、前端、质量 manifest、进程与纯规则检查无需数据库批准。静态 job 使用 `bash scripts/ai_static_scan.sh --static-only --top 10`，报告在 `artifacts/static-scan/static-only/`；不冒充完整任务扫描。

CI 直接执行八个产品 app 测试、前端产品测试、实际质量 manifest/静态检查及正式桌面与独立开发进程能力的直接验证。删除验收器/替身/fixture 自测与对应 Node SQLite IO 分组；I3、I1、I2、N-NARR、I-CACHE 保留为真实集成义务。后端 compile/arch/ADR 不启动 Repo 的检查独立运行。独立旧 schema 等额外数据库需求须事前明确核定；不得因额度不足删有效产品测试。遵循 AGENTS.md 最高原则，拒绝无实际可达依据的防御及测试。

所有 DB 相关运行须消费作者对该次具体命令、数量、来源、生命周期的事前批准，由既有 test_env owner 分配。当前无人值守 CI 尚无已核实的可信授权通道，DB 组在分配前明确 BLOCKED（exit 65）；不能由 CI 环境、默认参数或代理自授，也不能将独立 job 的绿色视为全量通过。Nightly 的全量测试和 Release 的预发布集成门禁同理，待实际批准通道核定后执行。保留既有 manifest 校验、模块规模观察及实际工具失败/独立业务义务，不新增审批服务、测试框架或平行报告体系。

## Historical Secret Removal

Gitleaks previously detected `tools/company-console/server/config.mjs:4` in Git history. Anthropic-compatible company-console integration is not part of the current product scope, so that historical config file has been removed from the current branch history instead of being allowlisted.

Do not reintroduce provider tokens or Anthropic-compatible credentials in source. If this integration is revived, credentials must come from environment variables or local untracked configuration.

## Known CI Gap

`pnpm tauri build` is required by desktop-first rules, but is not yet PR-blocking because GitHub runner dependencies are not stabilized. It must be enforced in nightly or self-hosted release gate until PR runner support is ready.

## Nightly

建议入口：

```bash
bash scripts/quality_accept.sh --tier nightly --surface tauri
```

Nightly 应覆盖：

- long session compression
- context source UI
- candidate adoption bridge
- adoption safety freshness
- stale conflict
- cross-work conflict
- canon conflict
- chapter draft generation

## Release Candidate

Status: planned, not yet enforced.

The following commands are target commands and must not be treated as currently executable until release-tier scenarios are registered in `quality/acceptance/scenarios.yml`.

```bash
bash scripts/quality_accept.sh --tier release --surface tauri --provider slice_verify
bash scripts/quality_accept.sh --tier release-real-llm --surface tauri --provider lmstudio
```

Current status: no active `release` scenarios are registered (`release-real-llm` currently only contains blocked pre-registration scenarios). Release Candidate gates are planned targets, not current gates.

Release Candidate 必须上传 `artifacts/slice-verify/**`、`artifacts/scenario-invariants/**` 和 `artifacts/static-scan/**` 作为 workflow artifacts，并保留失败诊断。

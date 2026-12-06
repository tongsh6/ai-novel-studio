# CI Gates

当前研发阶段只维护实际 CI 检查、按任务批准的本机集成验收和既有桌面打包入口。退役无授权条件的独立 Nightly workflow；不把设想中的发布候选门禁建设成常驻运行体系。

## PR Blocking

2026-12-06 B84 方案 B/C1：实际工作流以 `.github/workflows/ci.yml` 为准，独立源码、前端、质量 manifest、进程与纯规则检查无需数据库批准。静态 job 使用 `bash scripts/ai_static_scan.sh --static-only --top 10`，报告在 `artifacts/static-scan/static-only/`；不冒充完整任务扫描。

2026-12-06 减法收敛：退役 Semgrep `--config auto` 通用扫描及安装、专属解析与误报配置。现有九条处置全部为验收设施或测试误报，最近两次报告未发现独立产品缺陷；不再维持该泛化扫描成本。保留 Sobelow、Hex dependency audit、Gitleaks 及现役产品安全边界验证；这不是对 Semgrep 通用规则覆盖的等价替换。

CI 直接执行八个产品 app 测试、前端产品测试、实际质量 manifest/静态检查及正式桌面与独立开发进程能力的直接验证。Credo strict、arch check、前端 lint/test/audit/design trace 由静态扫描 job 单次执行，非零退出不可经处置豁免；backend 保留独立格式、ADR、codegen、Dialyzer 等检查，frontend 保留 schema drift 与 build。删除验收器/替身/fixture 自测与对应 Node SQLite IO 分组；I3、I1、I2、N-NARR、I-CACHE 保留为真实集成义务。独立旧 schema 等额外数据库需求须事前明确核定；不得因额度不足删有效产品测试。遵循 AGENTS.md 最高原则，拒绝无实际可达依据的防御及测试。

所有 DB 相关运行仍须消费作者对该次具体命令、数量、来源、生命周期的事前批准，由现有 test_env owner 分配。无人值守 CI 目前没有已核实的可信批准通道，涉及数据库的组明确 BLOCKED（exit 65）；不把无库检查通过冒充完整通过，不引入审批服务。原全量产品测试按任务在具体授权资源内执行，不依赖定时 workflow。

## Historical Secret Removal

Gitleaks previously detected `tools/company-console/server/config.mjs:4` in Git history. Anthropic-compatible company-console integration is not part of the current product scope, so that historical config file has been removed from the current branch history instead of being allowlisted.

Do not reintroduce provider tokens or Anthropic-compatible credentials in source. If this integration is revived, credentials must come from environment variables or local untracked configuration.

## Known CI Gap

桌面打包与冷启动的实际义务仍归 SU04；现有 Release workflow 保留，不冒充发布验证已完成。当前本机研发以 macOS 原生应用为验收面。真实模型、全量集成和桌面运行按实际任务、授权及具体场景 ID 执行；旧 nightly/release 标签仅作结果分类，不再有通用批量调度。缺证不签 PASS。

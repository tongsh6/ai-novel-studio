# Local Gates

本地开发优先跑最小但有代表性的 gate，避免把一次性人工确认伪装成已闭环。

## Backend

无库源码检查：

```bash
mix format --check-formatted
mix compile --warnings-as-errors
mix run --no-start scripts/arch_check.exs
bash scripts/ai_static_scan.sh --static-only --quick
```

数据库集成测试须在作者具体批准的现有 test_env run 内，先 `source scripts/lib/test_env.sh`、`novel_test_db_prepare --quiet`，再按 CI 中的实际八个产品 app 路径执行 `MIX_ENV=test mix test`；测试支撑 app 不是被测对象。前向迁移等确需不同 schema 的用例另核独立库授权，不借主库、不擅自补建。未批准则明确阻塞，不用开发/作者库。只复验实际产品义务，不重跑退役自测。

## Frontend

```bash
cd frontend && pnpm typecheck && pnpm lint && pnpm test && pnpm build
bash scripts/frontend_audit.sh
bash scripts/check_design_trace.sh
```

## Runtime Invariants

完整集成门禁在批准的 owner 内执行 `bash scripts/ai_static_scan.sh --top 10` 或既有 task_done 完整模式；保留 I3/I1/I2/N-NARR/I-CACHE 五组运行时不变量。pre-commit 只执行 staged diff/快速前端合规检查，commit 成功不代签完整集成门禁。未批准时完整扫描仍完成无库检查并报告 DB 组 blocked，非零退出。

## Scenario Acceptance

```bash
bash scripts/quality_accept.sh --list
bash scripts/quality_accept.sh --tier pr-smoke --surface tauri
# 批次语义（B41 CP2）：仅桌面原生（surface=tauri），active-only；blocked 记 skipped+reason 不中止；汇总在
# artifacts/quality-accept/batches/<...>/batch.json；退出码 0/1/65/66/67/69。
bash scripts/quality_accept.sh pr-smoke-core-reply --surface tauri
```

## Quality Manifests

`quality/acceptance/**` 的 manifest 门禁使用标准 YAML 解析器（PyYAML），不使用正则解析。

```bash
python3 -m pip install 'pyyaml==6.0.3'   # 一次性本地依赖（缺失时门禁硬失败）
bash scripts/quality_manifest_check.sh
```

`quality_accept.sh` 执行前会先做同一校验；非法 manifest 不会进入运行（退出 66）。

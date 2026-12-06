# Static Scan Reporting

静态扫描使用一份完整机器报告和一份 Top N 阅读报告。`top10.md` 同时展示问题、处置状态、理由与处理建议；`report.json` 保留所有工具结果、finding 与处置数据。长期处置仍以 `dispositions.json` 为准。

## Directory Layout

```text
artifacts/static-scan/
  report.json        # 机器可读完整扫描结果，临时产物，不提交
  top10.md           # 本次 Top N 问题及处置，临时产物，不提交
  raw/               # 各工具原始输出，临时产物，不提交

reports/static-scan/
  README.md          # 本约定，提交
  dispositions.json  # 长期处置台账，按 finding fingerprint 记录，提交
```

## Disposition DB

`dispositions.json` 以 finding fingerprint 为 key：

```json
{
  "tool|check|file|line|title": {
    "status": "fixed",
    "handling": "改为 wss 测试 endpoint，避免 insecure websocket 误报。",
    "recommendation": "生产环境继续通过 env.ts 统一生成 endpoint。",
    "owner": "ai",
    "updated_at": "2026-04-30"
  }
}
```

2026-12-06 减法收敛：finding baseline 自 2026-05-01 起一直为空，不参与阻断判定；退役其文件及读写、排序分支。独立 disposition.md 与 Top N 内容重复，合入现有 top10.md，不再生成。历史报告原件保持不变，不作为本次运行结果。

## CI Blocking Rule

CI 不只看工具命令退出码。任何未处置 finding 都阻塞。编译、类型检查、Credo strict、架构、测试、前端合规、设计追溯、任务规则及运行时不变量等非风险处置类检查只认真实退出码，不能借 `dispositions.json` 把失败变为通过。仅 Sobelow、Hex dependency audit、Gitleaks 的已解析问题可按以下规则认定误报、接受风险或暂缓；无有效 finding 的非零退出仍阻断。独立静态 job 已承接原 CI 重复检查。

允许通过的风险处置必须满足：

| Status | Required fields |
|---|---|
| `false_positive` | `handling` |
| `accepted_risk` | `handling`, `recommendation` |
| `deferred` | `handling`, `recommendation` |

`pending` 和仍被扫描命中的 `fixed` 都会阻塞 CI。`fixed` 只应用于历史处置说明；如果同一 fingerprint 仍然出现，说明尚未真正修复。

允许的 `status`：

| Status | Meaning |
|---|---|
| `pending` | 新发现或尚未判断 |
| `fixed` | 已在当前改动中修复 |
| `accepted_risk` | 确认存在但当前接受风险 |
| `false_positive` | 工具误报，附原因 |
| `deferred` | 暂缓处理，附后续建议 |

## AI Closure Rule

每次功能实现后运行：

```bash
bash scripts/ai_static_scan.sh --top 10
```

最终汇报必须同时说明：

- Top N 扫描结果：触及文件 / 严重度 / 工具来源
- 处置结果：已修复、接受风险、误报或暂缓，以及处理方案和建议

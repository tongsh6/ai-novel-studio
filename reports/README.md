# reports/ — 长期处置台账

> 跨次运行的长期台账（与单次证据 `artifacts/` 区分：artifacts 是一次性运行产物且 gitignore；reports 是需长期保留、跨运行累积的处置记录）。被静态扫描闭环引用（见 `../AGENTS.md` 静态扫描节）。

## 审查记录

以下报告保存固定时间点的审查发现、证据摘要与复验要求，作为长期处置依据；执行状态与整改 checkpoint 仍只维护在链接的原任务。

| 文件 | 内容与承接 |
|---|---|
| [2026-11-14-b84-implementation-review.md](2026-11-14-b84-implementation-review.md) | B84 实现独立审查及历次整改复核；最新[§16 REV-05/REV-04 独立复核](2026-11-14-b84-implementation-review.md#16-rev-05-与-rev-04-整改独立复核)：REV-04 精确用例及旧逻辑对照通过、可关闭；REV-05 独立16/16，但首次ready断言前blocker未登记兜底，继续开放。[§15 REV-01 第三轮整改](2026-11-14-b84-implementation-review.md#15-rev-01-复核缺口整改结果2026-11-14)保留PGID/借用/onSpawn修复与74/74，待另行独立复核；§9–14保留历史；执行状态见 [B84 原任务](../tasks/slices/B84-web-slow-tests-and-arch-debt.md) |

## 子目录

| 目录 | 内容 |
|---|---|
| `static-scan/` | 静态扫描长期处置台账（`dispositions.json`，详见 `static-scan/README.md`） |
| `gap-ledger/` | 截至 2026-10-30 的历史差距快照；生成机制已退役，仅供历史释证，见 `gap-ledger/README.md`。 |

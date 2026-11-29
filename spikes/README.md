# spikes/ — 技术选型可复跑验证代码

> 独立验证脚手架（独立 mix 工程，不参与产品 umbrella build）。承载 `docs/design/tech-stack/verification/` 列出的技术选型实测，提供"一键复跑"证据。
>
> 性质：历史验证资产，仅在复查早期技术选型时使用，不在产品主阅读/构建路径。

## 子目录

| 目录 | 内容 |
|---|---|
| `fts_chinese_search/` | CP5 `prose_search` 中文检索选型：SQLite FTS5 trigram vs unigram 字切分实测（详见 `fts_chinese_search/README.md`；被 `tasks/slices/UA01-judgment-driven-loop.md` CP5 引用） |

> 早期 `v2_verification/`（`paper_trail` / PostgreSQL 选型实验，产品未采用）已于 2026-11-29 清理，实测结论仍归档在 `docs/design/tech-stack/verification/`。

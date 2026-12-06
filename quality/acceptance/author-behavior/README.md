# Author Behavior Corpus & State Exploration（B70）

本目录是 B70 的冻结验证资产：**少量人工作者目标模板 + 离线冻结语料 + 状态矩阵 + oracle + provenance/split + 覆盖报告格式**。它只服务产品外验证 harness，不注册产品 runtime，不改变生产 contract。

设计语义、执行/判卷边界与 CP 验收要求见 [作者行为语料生成与状态探索验证设计](../../../docs/design/acceptance/author-behavior-corpus-and-state-exploration.md)；本 README 只索引运行资产，不另复制设计。

## 格式与文件

| 文件 | schema | 作用 |
|---|---|---|
| `target-templates.yml` | `author-behavior-targets/v1` | 人工维护的作者目标族：语义目标、允许动作/效果、禁止行为、状态维度、负例陷阱；不含逐条 UI 剧本。 |
| `states.yml` | `author-behavior-states/v1` | 合成作品状态夹具/矩阵：seed 构造、状态维度、全局不变量；默认只用合成样书。 |
| `cases.yml` | `author-behavior-cases/v1` | 冻结语料：目标族 × 状态 × 自然表达；含来源、split、允许结果、禁止行为、oracle 引用。 |
| `oracles.yml` | `author-behavior-oracles/v1` | 冻结硬不变量、允许结果集合及负例预期，供现役实际运行核验和独立审读。 |
| `regressions.json` | `author-behavior-regressions/v1` | 历史失败转回归台账，旧自动 promoter 已退役。 |
| `fixtures.yml` | `author-behavior-fixtures/v1` | 历史确定性刺激映射；旧语料替身已退役。 |
| `schemas/*.json` | — | 五类格式的 JSON Schema（目标/状态/案例/oracle/覆盖报告）；schema 版本一旦冻结，改版须新版本槽位，不得原地漂移。 |
| `coverage-report.example.json` | `author-behavior-coverage-report/v1` | 覆盖报告格式示例；真实报告由 CP1 生成到 `artifacts/author-behavior/`，不提交。 |
| `personas.json` | `author-behavior-personas/v1` | B72 的 12 个行为画像：表达、委托、澄清耐心、采纳、写入敏感、纠正/反悔、长输入、多作品与多轮倾向；不使用现实人口刻板属性。 |
| `schemas/personas.schema.json` | `author-behavior-personas/v1` | persona sidecar 的 JSON Schema。 |
| `schemas/generation-manifest.schema.json` | `author-behavior-generation-manifest/v1` | 离线生成预注册：来源、输入语义单元、persona、预算、隐私、输出与失败留痕。 |
| `schemas/generation-candidates.schema.json` | `author-behavior-generation-candidates/v1` | 候选包：审核状态、boundary/persona/layer、expected seed 派生、去重/泄漏、raw response 与覆盖报告；不等于冻结/PASS。 |

现役语料格式和引用由 `scripts/lib/quality/author_behavior.mjs` 的 loader/validator 及 `author_behavior_live_cases.mjs` 在真实场景输入选择时校验。旧独立校验 CLI、离线 oracle 与覆盖报告执行器已于 2026-12-06 退役。

## 事实分工（消费 B27 §9 / B34 / B42，不另造）

- `retrieved` ≠ `supplied` ≠ 模型自报 `used` ≠ `semantic_correct`。语料只冻结输入、状态及允许结果；实际证据按 B27/B42 业务判据核对真实请求和响应。
- 硬事实由现役真实产品场景核验，语义及文学质量独立审读。历史未覆盖和失败保持原状态，不以退役旧工具代签。
- 真实模型与确定性替身分开汇总；stub 不代签真实模型行为，真实模型不给机制 evidence 加分。
- 旧记录缺请求/供给证据时按 unknown，不回填。

## Provenance 与 Split

- `provenance.kind`：`human_template`（人工写定、可含同义改写入模板）、`derived_frozen`（从既有历史/夹具派生，必须给 `source_refs`）、`generated_frozen`（离线生成后人工冻结，必须给生成器版本、生成时间、源模板引用与 `expression_frozen: true`）。
- `split`：`dev`（开发调词）、`regression`（失败转回归/固定不得调词）、`holdout`（未参与调词，保留集）、`explore`（状态探索随机池，不参与固定回放判分）。
- 同一 `holdout` 表达不得以相同 normalized text 出现在 `dev`/`regression`；失败转回归必须新登记 case id 并保留原失败 case，不得原地改 split 洗白。

## 执行分层（复用 quality/acceptance/tiers.md）

| 层 | 内容 | 触发 |
|---|---|---|
| PR 子集 | `pr-smoke` 目标族代表 case（少量）+ 格式校验 | PR/改动影响面 |
| nightly | 冻结语料回放 + 硬 oracle + 允许结果集合 | nightly/发布前 |
| explore | 状态驱动随机探索（种子可复现、失败缩化） | 后台/夜间；不阻塞 PR |
| real-llm 语义子集 | 未参与调词的 holdout 表达，单槽、有预算；结果入 B42 release-real-llm 流程 | 独立预注册/资源窗口 |

## 当前状态

2026-12-06：以下为 B70 初始覆盖历史记录；旧 Strata holdout blocked 登记与独立生成器已退役。实际当前作者行为实模复用 B71 已登记 Splash case/冻结预注册；原 holdout 未覆盖范围、独立审阅与失败分母保持，不因入口收敛改签。

- B70（2026-10-30 done，CP0–CP3 验证基础设施）：当前冻结 corpus 为 **5 目标族 / 3 合成状态 / 17 cases**，split 为 dev 9 / regression 4 / holdout 4 / explore 0；表达来源为 15 条 human_template + 2 条离线 deterministic template generated_frozen，无真实作品数据。
- 扩展真实页面批次执行 **11/17 cases（确定性 11 pass）**；未跑 C-F1-003、C-F1-G01、C-F3-G01、C-F2-001、C-F2-003、C-F3-002。4 个 holdout 中 2 个有确定性运行、2 个未跑，真实模型仍只有 blocked 预注册，未加载/运行模型。
- 报告区分 declared/executed/evaluated：扩展批次 10 个负例陷阱 evaluated=0，HO3 未执行；`regressions.json` 尚无真实产品失败被 promoter 入库。覆盖、动作和实模残余以 [B70 原任务](../../../tasks/slices/B70-author-behavior-corpus-and-state-exploration.md) §6.5/§8 为准；历史 verdict 不自动代表后续 HEAD。
- 语料为合成样书，不含作者真实作品数据；生成模型默认不读取真实材料。

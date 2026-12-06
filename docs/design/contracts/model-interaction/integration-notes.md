# 协议候选包归档说明与基线差异

## 本次任务边界

本次只把用户已确认交付的协议包纳入现有文档/质量/脚本目录。保留源包的术语、组织、例子与基线，不借归档重设计协议，不把合成期望值变成运行事实。源包 SHA-256：`116f10194a5f710a7af963626023f17667ae66916dbd5cf994e70d6474664923`。

源包固定代码基线是 `f13ff6406a002eff54397b906872255048c31763`；归档前实际读取的分支 HEAD 是 `04492ea3b7a08cd4ce363110c099c6b4446a7488`。后者比前者多一个提交，变更仅涉及 VS-00M、B87 R07/R08。源包声明通过的 9/44/56/244/150 等校验只对应原包语义，不能据此宣称满足后续新增约束。

## 正确归属

| 材料 | 归属 | 唯一责任 |
|---|---|---|
| 协议规范、字段说明、来源/存在性映射 | `docs/design/contracts/model-interaction/` | VS-00M 设计候选附件 |
| JSON Schema | `docs/design/schemas/model-interaction/` | 候选 Schema；明确排除自动前端 codegen |
| 任务/工具/要素快照、字段字典 | `docs/design/contracts/model-interaction/reference/` | 只读审查快照，非第二 registry/领域 SSOT |
| 场景覆盖与反例设计 | `docs/design/acceptance/model-interaction-coverage.md` | 验收设计，不登记产品 PASS |
| 合成正例、反例、拆分视图、wire 参考 | `quality/acceptance/fixtures/model-interaction/` | 固定源基线的只读设计样例，不作现役验收输入 |
| 可运行验证/参考投影 | 原 `scripts/model_contracts/model_interaction/`（2026-12-06 退役） | 仅历史归档设施，不再执行 |
| 历史运行报告与临时 wire | `artifacts/model-contracts/vs00m-design/<run>/` | 原始证据保留，不新增复跑义务 |

没有创建顶层 specs/plans/tools/notes 平行项目。每个新增目录具有 README，父索引逐级可达；VS-00M、B87/R00、验收矩阵和脚本交叉引用。

## 与最新提交必须对账的项目（未擅自改源包）

| 最新 VS-00M/R07/R08 要求 | 原包表达 | 本次处理 |
|---|---|---|
| 候选正文工具存在时 content 必须 null；说明字段与正文分工 | 原包沿用 `submit_tentative_artifact`，部分具体字段和 checker 仍对应源基线 | 不把“100 个样例通过”当成新规则通过；R07 审查并补相应反例 |
| `{ok,data,error_code,message,retryable,observation_ref,budget_after}` 工具结果 envelope | 原包为原基线的 ToolResult 设计形态 | 保留，标为待 R07 对账；不新增第二正式 envelope |
| stream:true 必须区分实际 SSE 与重组结果 | 原包 wire `*.response.json` 是最小归一/重组参考片段，不是完整 SSE 轨迹 | 明确材料层次；不得拿片段冒充真实流；R07 需真实 SSE 证据 |
| `write_candidate`、`paragraph_only`、`coverage_note`、`change_reason` 等最新用语 | 原包沿用 `target_segments`、`submit_tentative_artifact`、`rationale` | 名称/字段不自动替换；R00/R07/R08 查现有实体并完成正式裁决 |
| decision 由应用解析，不给模型自填执行事实 | 原包区分模型返回和系统 Outcome | 可作为对账输入，不声称全量实现/覆盖 |

上述是来源差异，不由本次归档决定哪一个设计应替换另一个；真实代码/冻结契约对齐仍由原 B87 负责。

2026-11-30 R08 作者确认后续现行裁决：[VS-00E §7.2](../VS-00E-prose-execution-quality-contract-pack.md#72-r08-评审原句与位置的责任边界2026-11-30作者确认)。历史候选包 `report_quality_findings` 的 `sentence_start/end`、`candidate_id` 是原模型输入形状，不再作为现行生产工具合同；现行模型输入只提交精确引文及可选 `form_candidate_ref`，应用自行绑定坐标，现行 TurnResult 完整证据合同不变。原包校验仅证明原基线，不成为兼容要求。

2026-11-30 R08 第三组现行裁决：旧 `continuation_decision` 独立工具和执行路径退役，当前续行仅走 `agent_plan_revision` 与既有 `ask_author`/`report_capability_gap` 的互斥出口，见 UA-01。原包中的旧工具定义、任务 profile、字段字典及 26-partial-read 样本保留为固定源基线的离线设计材料，不是生产注册、当前合法工具或兼容承诺；不改源清单/原样例字节，不以离线原包 PASS 代当前验收。B27 CP0 的 SP02 仍为原不可用快照，后续真实输入和恢复由现 R08/B71 验收；不追改冻结卡或 V2 预注册。

## 去重和内容保真

原包 `complete-request-response.json`、`examples/read-first/full-exchange.json` 与 `examples/exchanges/05-full-local-revision.json` 完全相同。归档时只跟踪后者为唯一完整主样例，另外两条路径转换为导航别名；对照 SHA-256 保存在 [迁移清单](integration-manifest.json)。`read-first` 的请求/响应/结果是该主样例的只读教学视图，历史校验已检查相等。

Schema、正例、反例、wire JSON 与应用后正文保持原始字节；归档时仅适配 Markdown 链接、目录/命令路径、元数据的文件定位和原离线脚本的读写路径。既有运行报告仍留在 artifacts，不再要求重新运行已退役工具；完整原包仍可供历史复核。

## 防止意外成为生产输入

实际 `frontend/scripts/codegen-schemas.mjs` 会递归扫描 schemas 下所有 JSON。补丁只为 `model-interaction/` 草案新增明确排除项，与已有 author_visible 独立处理相似；不改变现役 Schema 的输入集合、不新增 TypeScript 生成类型、不让审查镜像成为生产 registry。将来正式批准时必须按消费者逐项接入，不可直接取消排除后宣称完成。

## 运行与验证（历史设施退役）

2026-12-06：原 Python 离线校验、参考投影、路径辅助、专属依赖及脚本索引整套退役。它们只验证固定旧样例与参考投影的内部一致性，没有生产或现役验收消费者；当前 B87/B94 以真实产品契约、实际请求/响应和桌面行为为准。B84 历史审计的保留建议不再适用于此执行设施，原审计记录仍保留。历史 `integration-manifest.json`、固定样例、Schema、来源哈希与已有报告不改写；清单中的原执行路径仅记录当时归档，不代表当前可执行文件。历史运行未证明现行契约，也不代替 `mix check`、现役 codegen 或原生验收。

## 2026-12-06 历史候选镜像移出工作树

原始交付固定在 Git `89b44a95e22f0c4902c5dfff5002838b3097b12d`：`quality/acceptance/fixtures/model-interaction` tree `40b54f86944d8325df4d34a575faff679de1c2e4`；`docs/design/schemas/model-interaction` tree `faa06b8269b7e14d01d16f0cb6a88403b9f6974c`。核对开工工作树与该提交的差异只有 README 状态说明，样例/Schema 原始字节没有变更。现移除无现役执行消费者的历史派生样例、参考 wire、拆分视图和候选 Schema 镜像；工作树保留原主样例与引用映射，以及现行设计/历史判据、源清单和本说明。历史清单中的原路径按固定提交解析，不修改原始 hash；真实运行报告、作者数据、原始源包及用户确认的完整设计事实均不删除。当前 Schema 目录不再放此候选镜像，也无需为它单独设置前端 codegen 排除。查看旧 Schema 示例：`git show 89b44a95e22f0c4902c5dfff5002838b3097b12d:docs/design/schemas/model-interaction/request.schema.json`。这里的退役不表示 B87/B89 产品义务已闭合，也不恢复旧校验体系。

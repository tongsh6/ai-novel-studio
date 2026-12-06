# 模型契约探针索引

2026-12-06：VS-00M 固定候选包的 Python 离线校验与参考投影整套退役。历史设计材料与原始证据见 [归档说明](../../docs/design/contracts/model-interaction/integration-notes.md)，当前验证只走现役产品契约与实际 Provider / 桌面入口。

通过 `bash scripts/probe_run.sh <script> <provider> <runs>` 执行；不写作品数据。

| 文件 | 角色 |
|---|---|
| `judgment_protocol.exs` | 生产判断协议与判断质量 MBC。 |
| 计划修订与恢复 | 已收敛到实际 `agent_plan_revision` 请求、R08 专项及原生 B71 恢复验收；旧独立续行探针退役。 |
| `tool_call_compliance.exs` | 计划起草单次 auto 工具调用 MBC。 |
| `single_call_compliance.exs` | B26：生产唯一性与六类普通/业务输出的单调用机制守卫；真实 provider 参数继续运行生产判断 MBC。历史两段式仅留既有原始报告/隔离快照，不再链接生产。 |
| B26 CP0 冻结对照证据 | `artifacts/model-contracts/b26-cp0/` 的原始案例与双臂快照只读保留，可继续核验既有报告。跨版本执行器已于 B87 R02 退役；当前生产探针只接原生 Scope，不重解释旧文本上下文。 |
| B27 CP4 历史双臂评测 | 2026-12-06 整组退役（运行器、专属 DB 支撑、评分器、盲评与二次复核脚本）；历史案例、原始报告与失败保留，现役验证沿 [B27 任务](../../tasks/slices/B27-systematic-prompt-and-intent-integration.md) 的 B33/B71 等真实入口承接，不复活旧 runner。 || `prompt_prefix_live.exs` | 真实厂商缓存基线入口，支持 Gateway 注册的真实 Provider。 |
| `prompt_prefix_probe.exs` | 生产单调用判断 + 逐请求原生 HTTP/SSE、usage、纠错计数与同请求控制报告。 |
| `request_cost_baseline.mjs` | R01 现役原生同源测量 CLI：`restore-snapshot`、`preflight`、`prepare`、`capture`、`verify`、`manifest-field`、`runtime-env`。复用 `request_cost_capture.mjs`；旧历史报告重算、七对构造与配对、独立 bootstrap/Splash 请求体探针已退役，原始证据和 R19 实际测量义务不变。 |

## 缓存基线

`PREFIX_PROBE_PROFILE_DIR` 显式指定既有桌面 profile 目录，仅在当前 BEAM 内存使用其中的
Provider 设置和凭据，不修改文件。未提供凭据的通道记 blocked；不加载或切换本地模型。
`PREFIX_PROBE_LABEL=baseline` 指定标签，结果在 `artifacts/model-contracts/prefix-live/<label>/`。
默认顺序是生产单调用、更换作者输入、更换稳定前缀、独立样本的同请求复测；
`PREFIX_PROBE_MODE=single` 仅执行首个生产调用（纠错单列）。缓存 miss 是基线事实，不等于协议失败；
缺字段记 unobservable，非流式耗时不冒充 TTFT。原始证据不含认证头。

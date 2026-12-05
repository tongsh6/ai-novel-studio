# 模型契约探针索引

## VS-00M 离线设计候选

[model_interaction/](model_interaction/README.md)：Schema、合成正反例、原生格式参考映射及导航/哈希检查。用 Python 独立运行，不走下述真实 Provider 探针，不写作品数据，也不证明模型语义/页面行为。

通过 `bash scripts/probe_run.sh <script> <provider> <runs>` 执行；不写作品数据。

| 文件 | 角色 |
|---|---|
| `judgment_protocol.exs` | 生产判断协议与判断质量 MBC。 |
| 计划修订与恢复 | 已收敛到实际 `agent_plan_revision` 请求、R08 专项及原生 B71 恢复验收；旧独立续行探针退役。 |
| `tool_call_compliance.exs` | 计划起草单次 auto 工具调用 MBC。 |
| `single_call_compliance.exs` | B26：生产唯一性与六类普通/业务输出的单调用机制守卫；真实 provider 参数继续运行生产判断 MBC。历史两段式仅留既有原始报告/隔离快照，不再链接生产。 |
| B26 CP0 冻结对照证据 | `artifacts/model-contracts/b26-cp0/` 的原始案例与双臂快照只读保留，可继续核验既有报告。跨版本执行器已于 B87 R02 退役；当前生产探针只接原生 Scope，不重解释旧文本上下文。 |
| `b27_semantic_eval.exs` | B27 CP4 双臂 episode 运行器：`--arm old` 回放 CP0 冻结快照、`--arm integrated` 走当前生产入口（`DialoguePlanningService.plan_agent_run/3` + 判断循环 + 真实 provider，provider 边界采集），落逐 episode 证据到 `artifacts/model-contracts/b27-cp4/`；`--check-snapshots` 校验 20/20。 |
| `b27_episode_support.exs` | `b27_semantic_eval.exs --arm integrated` 的私有支撑：隔离 test DB + Sandbox、合成夹具 seed（与 CP0 同源确定性 UUID）、生产 planner step 驱动到 complete、provider 边界采集读取。不修改产品代码。 |
| `b27_semantic_score.exs` | B27 CP4 rubric 判卷与门槛聚合：`--gen-templates` 生成隐藏 arm 的逐例判定模板、`--score` 按 §6.1 全门槛聚合 PASS/FAIL、`--self-test` 用合成判定做正/反例自测；不自动判卷、不调用模型。 |
| `b27_blind_judge.exs` | B27 CP4 盲评 judge 驱动：用**不同于被评臂**的外部模型（默认 LM Studio，拒绝 `iq3_s`）逐 episode 判卷；隐藏 arm 标签，原始 prompt/响应/usage 落 `judge/`，judgments 落 `judgments/`；judge 不可用 BLOCKED 留证，不伪造判定。 |
| `prompt_prefix_live.exs` | 真实厂商缓存基线入口，支持 Gateway 注册的真实 Provider。 |
| `prompt_prefix_probe.exs` | 生产单调用判断 + 逐请求原生 HTTP/SSE、usage、纠错计数与同请求控制报告。 |
| `request_cost_baseline.mjs` | B87 R01 薄 CLI：只做参数/命令/退出码，调用 `lib/native_ui/request_cost_capture.mjs`；`restore-snapshot`/`preflight`/`analyze`/`prepare`/`capture`/`verify`，以及 batch 数据读取 `manifest-field`/`runtime-env` 与 `verify-runtime-facts`（不把 manifest require 成 JS）；R05 `analyze-pairs <recipe> --before <dir> --after <dir> --out <dir>` 直接调用 `lib/native_ui/request_cost_pairs_evidence.mjs`，复用既有单请求字节 owner，只比较成立的七对构造请求。 |
| `request_cost_construct.exs` | R05 七对请求构造 driver：同一冻结 recipe、源码身份与一致初态 DB，经当前 checkout 的 DPS/AgentRun/Gateway/Splash 真实通路截获请求；transport 固定响应只结束构造，不是实模、Token、耗时或质量证据；同一冻结 driver 按实际判断工具 schema 选择唯一已声明的作者说明字符串 `reason`/`author_reasoning`，并在 schema 声明范围时供应固定 `whole_chapter`；不依赖根 required 或按 arm 猜测。固定文本与空工具 content 不变，实际脚本响应及新增字段随请求原样记录。输出仅在 `artifacts/slice-verify/b87-r05-20261118/`；DB/checkout 由外部准备。 |
| `request_cost_runtime_bootstrap_check.sh` | 无模型 bootstrap 核对：一次性测试库+临时端口启动现有 `slice_verify_server.exs`，采集同进程白名单 runtime facts，核对后只清理本任务进程；不启动 GUI、不发 generation。 |
| `request_cost_splash_body_check.sh` | 无模型 Splash 请求体核对：从 runtime recipe 注入 env，经现役 adapter 的 test-only eventsource 边界输出 model/reasoning_effort/has_thinking；不连网络。 |

## 缓存基线

`PREFIX_PROBE_PROFILE_DIR` 显式指定既有桌面 profile 目录，仅在当前 BEAM 内存使用其中的
Provider 设置和凭据，不修改文件。未提供凭据的通道记 blocked；不加载或切换本地模型。
`PREFIX_PROBE_LABEL=baseline` 指定标签，结果在 `artifacts/model-contracts/prefix-live/<label>/`。
默认顺序是生产单调用、更换作者输入、更换稳定前缀、独立样本的同请求复测；
`PREFIX_PROBE_MODE=single` 仅执行首个生产调用（纠错单列）。缓存 miss 是基线事实，不等于协议失败；
缺字段记 unobservable，非流式耗时不冒充 TTFT。原始证据不含认证头。

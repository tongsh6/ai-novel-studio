# B42：真实模型行为与求证证据分层

- 状态：**doing（CP0–CP3 与 §12 历史交付保留；§13 CP0–CP3 done；2026-11-13 作者选 A：用 Splash 补 AU-15 预注册/driver，先跑 A0/A1/A2；CP4 真实运行待执行）**。
- 登记日期：2026-10-27；来源：`release` / `release-real-llm` 均为 0 注册场景，实模与 deterministic 结果混在 nightly，AU-15 还缺 Base→Observation→used refs 的证据字段。
- 上游：[B41](B41-quality-evidence-foundation.md)、[AU-15](../../docs/design/acceptance/author/AU-15-evidence-seeking-authoring.md)、[B39](B39-evidence-seeking-authoring.md)、原 `quality/acceptance/tiers.md`（已退役）。


## 分文档入口

[全部子文档](B42-model-behavior-evidence-tier/README.md) · [当前排期](../NEXT.md)

按本次操作打开下表中的原文。各步的进度、反例及验收记录随对应子文档维护，整体状态、共同约束和剩余范围仍归本任务。

**协同核查与共用要求**

- <a id="instruction-consumption"></a>[实际请求中的创作依据与模型使用](B42-model-behavior-evidence-tier/consumption.md)

**原阶段记录与证据**

- [CP0 至 CP3 的取证实现记录](B42-model-behavior-evidence-tier/early-evidence.md)
- <a id="10-cp4blocked-登记不执行不代签"></a><a id="101-au-15-预注册与-driver-准备"></a>[CP4 实际运行、阻塞和准备](B42-model-behavior-evidence-tier/cp4.md)
- <a id="12-证据完整性回补2026-10-29-done"></a>[证据完整性回补](B42-model-behavior-evidence-tier/coverage.md)
- <a id="13-元原则整改实际请求输入绑定"></a>[实际请求的来源绑定及余项](B42-model-behavior-evidence-tier/input-proof.md)

## 真实观察的取证链

沿主 Agent 实际请求和工具调用，分清首次底座、实际读取、后继请求与作者最终看见的正文。必须能指出一次没有相应证据时模型如何澄清或保留未知。与 B39/B71 共享原始材料，AU-15 原样本/独立评审和失败仍按原条件；撤掉重复证据判定器不解除证明义务。

**B91 2026-12-09 新的实际行为反例**：人物生成实际阅读两章并交付三份候选，但林棠具体药铺身份称谓不确定，候选称「药铺东家」且摘要自身承认未知（已舍弃，未写正式档案）；关系盘点区分已舍弃档案和已采纳正文，但对留渡情况及林棠否认记录作出超出文本的确定断言；连续创作最终总结首句称所有候选待采纳，而实际第3章已采纳且后继真实请求已有该裁决。沿 B39/B42 实际请求→观察→使用→输出链核定事实、推断、未知与新创作建议，先确认是否缺结构化材料，不能从素材已供应直接证明正确使用。保留真实反例，不计入原冻结 AU-15 分母，不推断所有模型普遍表现；原件见 [B91](B91-agent-turn-step-execution.md#目标驱动执行与固定步数退出2026-12-09作者裁决)。

**2026-12-11 实际 P1 第五章反例**：五次生成/改稿工具请求均含完整实际作者输入、与当前正式稿逐字节一致的第四章作者编辑裁决内容，以及第一、二章真实先前读取；后继模型却仍写“前日”并称已逐条核对，新增前章不存在的递锹行动。未实际读第四章和伏笔，也未声明它们为正式文学来源。此例明确区分已供给的历史裁决文本、当前可用正式观察、模型实际声明与文学效果；不能以没有重新调用读工具判定供给缺失，亦不能以有正文证明实际理解。两次真实定向修改重现候选身份/范围差额，唯一实施归 [P1 第五章检查点](VS00D-G-GAP-RECONCILIATION.md#第五章事实核查与重复候选修订差额2026-12-11)，不重开 AU15 历史分母、不增加模型评估专项。

## 1. 目标

建立两类不可互相代签的证据：

1. **机制证据**：计划、工具、观察、状态、持久化、恢复、页面操作和 adoption 是否按契约执行。
2. **模型行为证据**：真实模型在自然输入下是否自行选择求证、使用观察、承认未知或仍忽略证据。

同时让原生系统驱动、浏览器驱动、不同 provider/model、尝试次数、失败分母和保留措辞可机读，避免 HTTP 200 或 stub PASS 被写成模型语义 PASS。

## 2. 开工七问

1. **Contract**：B41 verdict、VS-00K/AU-15 的 Base/Observation/used refs、B27 实模双臂与保留集、原生/浏览器 driver 证据格式。新字段必须 additive 并有版本。
2. **Invariant**：实模与 stub 分 verdict；`supplied≠used`；未自报告=unknown；观察必须进入后续真实请求；输入/参数/重复数/禁答集/失败分母先冻结；缺凭据只能 blocked，不能 PASS。
3. **Boundary**：quality schema/runner/report、外部 verifier、原生证据索引、AU-15/B27 fixtures。生产 `apps/` 不改，不新增模型分支或专用 packet。
4. **Consumer**：B39/AU-15 实模求证、B27 语义评审、release 审核者与后续原生场景。
5. **Proof**：模型行为场景至少独立 2 次且全过才可选为通过，timeout/格式失败入分母；保留未调词措辞；browser/native、driver/provider/model、actual_model 可回放；观察 refs 与后续 provider call 顺序可判。
6. **Acceptance Driver**：真实 Tauri 原生系统 UI + 真实 provider，外部保存请求/响应、观察、页面和 DB 快照；产品验收感知逻辑 **no**。
7. **Exploration**：真实观察及 refs 必须来自作品读取，非硬编码；能沿 observation→provider_call→used refs 回查，不把工具日志当模型已读。

## 3. Checkpoint

| CP | 范围与完成标准 | 状态 |
|---|---|---|
| CP0 | 冻结模型行为/机制两类结果、输入参数、重复与保留措辞、凭据 blocked 和分母语义 | **done（2026-10-27）**：契约见 §6；additive sidecar 版本策略冻结，B41 `quality-verdict/v2` 不改 |
| CP1 | `release-real-llm` tier/结果层落地；与 deterministic nightly 分开汇总；模型/参数/actual_model/驱动可回放 | **done（2026-10-27）：结果层落地 + registry 空为已知未闭环**；`release_layer.mjs` + CLI + `quality_accept.sh --tier release|release-real-llm` 接线 + 测试；空 tier 显式 not_run（exit 65）；真实 provider PASS 反假绿规则落地；tier 非空不伪造 |
| CP2 | 求证证据字段：`base_refs`、请求观察、`observation_refs/outcome/source_revision/coverage`、`observation_to_provider_call`、`used_context_refs/unbound_refs/unknown/preparation_outcome/stale_on_restore/replay_provider_called` | **done（2026-10-27）**：`evidence_chain.mjs` + 历史 artifact 只读读取 + 测试；集合/顺序/unknown 语义冻结 |
| CP3 | 原生证据发现：run/final/failure/scoped checks/termination/native-transport/AX/DB snapshot 统一 run manifest，含生产指纹与 scoped 范围 | **done（2026-10-27）**：`native_run_manifest.mjs` + 真实历史目录验证 + 测试；final+failure 并存不得只看 final |
| CP4 | AU-15 A0/A1/A2 预注册与真实运行；B27 语义 fixture 另按原 rubric，不与求证共享通过线；报告分机制/模型行为/文学评价。涉及 AU-15 的真实创作求证执行必须先经 ADR-0030 Accepted，证据基建不代替该决策 | **blocked（真实运行）**：ADR-0030/VS-00K/AU-15 已于 2026-10-29 Accepted；可准备预注册，产品/driver 与资源前置见 §10，未运行不写 PASS |

## 4. 非目标

- 不用真实 HTTP 200 代替模型自主求证或文学判断。
- 不把 stub 排好的探索步骤写成模型选择。
- 不要求所有场景都跑实模；凭据/平台缺失必须 blocked。
- 不把 scoped 原生结果外推为全矩阵、全供应商或文学收益。
- 不把 I10 人工盲评合并进自动模型行为 verdict。

## 5. 验证与恢复

- `release`/`release-real-llm` 有明确归属与分层结果层（CP1 done）；但当前仍 0 注册场景，tier 非空由 CP4（blocked）承接，本轮不得写成「不再为空」已达成。实模结果不与 deterministic 聚合为单一 PASS。
- A0 Base 足够可不探索；A1 人物承诺、A2 时间关系使用同一产品链，无领域专用分支。
- 关键缺事实场景独立≥2次全过，保留至少一种未调词措辞，失败入分母。
- 每个观察可追到 source/work/authority/version/coverage 与后续真实 provider 请求；未读取 ref 不得成为 used evidence。
- 恢复时先读 B41 verdict 和 B39 预注册，缺字段只能标 evidence_missing，不能补写 PASS。

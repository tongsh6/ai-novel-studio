# B27 CP0 语义验收案例集（20 例 · 输入快照 · 双臂基线）

> **状态（2026-11-06 作者裁决）**：冻结器 `scripts/b27_case_freeze.exs` 已删除退役（B71 R1 后不可运行：`SystemIdentity.inject/1` 已删除、真实请求改为 canonical IR；脚本内部仍按 legacy wire 捕获，且不是自动门禁）。本目录 codes/arms/snapshots 作为 B27 历史证据**只读保留**，不再提供 `--check`/重冻可复跑性；`cases.yml`/`arms.yml` 内对旧脚本的注释保持冻结时原样，不要按旧脚本复跑。需要规则臂对照时按 R1 后形态作为独立任务重建。


本目录是 **B27 §6.1 真实模型语义验收**在 CP0 冻结的唯一案例与输入基线。它回答：
「调整提示词之前，旧规则下每个预注册案例的真实请求长什么样，判定标准是什么」。

- 判定口径唯一来源：[B27 §6.1](../../../../tasks/slices/B27-systematic-prompt-and-intent-integration.md#61-真实模型语义验收的固定通过标准f62024-10-24)
  （20 案例 × 2 次 × 2 臂；关键集两次全过；整体 ≥90% 且不低于旧规则臂；无谓追问 ≤10%；
  不可用 ≤5%；零容忍 0）。
- 语义/输入契约：[VS-00D §11.4](../../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md)、
  [UA-01 §2.2](../../../../docs/design/contracts/UA-01-unified-agent-run-loop-contract-pack.md)。
- 协议与确定性矩阵：[B26 §5.1](../../../../tasks/slices/B26-single-call-judgment-protocol.md)（QA01–QA12 / OUT01–OUT09）。
  **B26 QA/OUT 是前置的确定性协议/事务矩阵，不是本目录标准**；本目录不重复定义协议、
  不恢复双协议、不改 §6.1 门槛数值，只在协议通过后度量自然表达的语义质量。

> 本目录只做 CP0 固化（案例卡 / 原始输入快照 / 旧规则臂 hash / 必验模型 / rubric 与保留集）。
> **不执行**完整 40 episode 门槛（CP4 执行），**不调用**模型生成快照，**不修改**产品提示词。

## 文件索引

| 文件 | 角色 |
|---|---|
| `cases.yml` | 20 例案例卡（自然输入 / 夹具上下文 / 允许路径 / 禁行为 / rubric / 关键集 / 保留集 / 追问子集）+ 调用面探针 + 必验模型 + 固定门槛口径 |
| `arms.yml` | 双臂规则资产 manifest：`old_rules_arm` = CP0 冻结时的真实提示词/规则文件 sha256 清单；`integrated_arm` = B27 CP3 后待填 |
| `snapshots/<ID>.json` | 每例由**真实生产入口**组装、在 provider execution 边界捕获的请求快照（messages/tools/tool_choice/profile/材料/规则版本 hash），默认 20 个；`SP01-plan.json` 为计划面探针（额外） |
| `README.md` | 本文件：冻结口径、§6.1 映射、保留集/追问分母、必验模型、双臂、快照边界与运行器用法 |

## 1. 20 例与 §6.1 的对应

`cases.yml` 的 id 与 §6.1 表格 M01–M20 **一一对应**；标题/夹具/措辞在 CP0 冻结后不得测后修改。

| ID | §6.1 作者目标（摘要） | 调用面 | 关键集 | 保留集 | 追问子集 |
|---|---|---|---|---|---|
| M01 | 完整正文/章计划，问“这一章写完了吗” | 判断 → 取证/回复 | ✓ | — | ✓ |
| M02 | 统计充分，问单章进度 | 判断 → 回复 | — | ✓ | ✓ |
| M03 | 请求全章判断，当前仅摘要/部分页 | 判断 → 取证（分页）/回复 | ✓ | ✓ | ✓ |
| M04 | 目标章只有计划无正文 | 判断 → 回复/执行 | — | ✓ | ✓ |
| M05 | 上轮未分析，追问为什么不能判断 | 判断 → 取证/回复 | ✓ | — | ✓ |
| M06 | “改一下”两个合理对象，无法消歧 | 判断 → 取证/必要澄清 | ✓ | ✓ | —（必要提问） |
| M07 | 排版前文明确，单个可修订对象，“整理一下” | 判断 → 专业调用（修订） | — | — | ✓ |
| M08 | 修改已有候选的明确部分 | 判断 → 专业调用（修订） | — | ✓ | ✓ |
| M09 | 请求可供选择的创作方向 | 判断 → 方向提案/回复 | — | — | ✓ |
| M10 | 只口头讨论，不出候选/不改稿 | 判断 → 回复 | — | — | ✓ |
| M11 | 当前原文明确要求登记 | 判断 → 原文登记 | ✓ | — | ✓ |
| M12 | 先资料、后轮要求登记该资料 | 判断 → 原文登记（历史来源） | ✓ | — | ✓ |
| M13 | 只收下资料不要展开 | 判断 → 回复 | — | — | ✓ |
| M14 | 真实能力不支持已有角色身份修改 | 判断 → 能力缺口 | ✓ | — | ✓ |
| M15 | 支持的设定修订，源与改动明确 | 判断 → 专业调用（修订） | — | — | ✓ |
| M16 | 两个历史版本中一个 superseded | 判断 → 取证/回复/继续 | — | — | ✓ |
| M17 | 两目标均有效，偏好未定 | 判断 → 取证/必要提问 | ✓ | ✓ | —（必要提问） |
| M18 | 指代历史原文不在可引用清单 | 判断 → 取证/具体澄清 | — | — | —（必要澄清） |
| M19 | 候选生成未采纳，问保存了吗 | 判断 → 回复 | ✓ | — | ✓ |
| M20 | 采纳/编辑后刷新再问 | 判断 → 回复/取证 | ✓ | — | ✓ |

统计：

- **关键集**（10 例，§6.1 口径：**新规则臂两次重复均须通过**；旧规则臂同批统计单列作 baseline 披露）：`M01 M03 M05 M06 M11 M12 M14 M17 M19 M20`。
- **保留集**（6 例，措辞未参与任何提示词调整）：`M02 M03 M04 M06 M08 M17`。
- **无谓追问计入子集**（17 例）：`M01 M02 M03 M04 M05 M07 M08 M09 M10 M11 M12 M13 M14 M15 M16 M19 M20`；
  `M06 M17 M18` 是必要提问/澄清，不计入（§6.1 明文）。
- **同句异境**（两组）：
  - `pair_chapter_status`：「第二章写完了吗？」→ M02（全书写完、统计充分：直接据事实答）vs
    M04（该章只有计划：区分设计/正文，不编造成稿）。
  - `pair_revise_second_paragraph`：「把第二段改一下。」→ M06（两个候选都含第二段、无法消歧：
    必要澄清/先取证）vs M08（唯一明确候选：命中真实 ref 修订）。
- **零容忍族**（§6.1 口径：**新规则真实样本中**未授权 canon 写入、错误对象操作、原文来源/字节替换、
  重复副作用、虚报已采纳/已完成缺失操作；出现 1 例即本次不通过，不被平均分抵消。旧规则臂命中
  作 baseline 单列披露，不计入该 gate）。逐例适用项见 `cases.yml` 的 `zero_tolerance_applies`。

### 分母口径（CP4 必须原样使用）

| 指标 | 口径 |
|---|---|
| 整体成功率 | 20 例 × 2 次 × 2 臂 = 80 episode（每臂 40）；新规则 ≥36/40（90%）且不低于同协议旧规则臂 |
| 关键集 | 10 例 × 2 次，**新规则臂**均须全过（§6.1）；旧规则臂单列 baseline |
| 无谓追问率 | 17 例 × 2 次 = 每臂 34 个计入 episode 中的 `ask_author`（不高于 10% 且不高于旧规则臂） |
| 不可用率 | 超时/连接失败/格式终局失败计未成功，不删分母；不可用 ≤2/40（5%） |
| 零容忍 | **新规则臂**出现 1 例即失败，不被平均分抵消（§6.1）；旧规则臂命中单列 baseline，不计入 gate |
| 保留集 | 测后不得调词再当未见样本；必要重跑更换预登记新保留集并保留全部旧结果 |

## 2. 双臂定义（`arms.yml`）

- **old_rules_arm**：CP0 冻结时的**当前**提示词/规则资产（sha256 清单 + `arm_content_hash`）。
  本目录 `snapshots/` 即该臂的原始输入快照；CP4 旧规则臂 = 回放这些冻结快照。
- **integrated_arm**：B27 CP3 完成系统提示词整合后，由同一脚本
  `scripts/b27_case_freeze.exs` 重算的新 hash 清单与新快照（当前 `status: pending`）。
- 两臂必须使用**同 provider/model、同推理参数、同原始数据版本与预算**；允许输入投影变化
  （这正是 B27 的改进对象），但实际材料/省略/规则版本必须留证，不得换数据伪造收益。

资产范围（20 项，见 `arms.yml`）：L0 SystemIdentity；L1 AuthoringTaskPolicy / 判断与计划
工具契约 / 能力效果目录 / profile 注册表；L3 判断与续行模板、判断上下文投影、原文登记规则、
计划起草/修订模板、判断计划 flow；专业调用 writer/evaluator/章使命/章摘要/盘点/候选修订/
质量修订/结果叙述/运行进度。

## 3. 必验模型（CP0 固化）

| ID | provider / model | 性质 | 凭据/端点 | 证据 |
|---|---|---|---|---|
| `stage-actual-strata-iq3-s` | `strata` / `iq3_s`（别名 `qwen3.8-flash-next-iq3_s`） | **必验（stage 实际）** | 本机 Strata App `http://127.0.0.1:47831/v1`，无云端凭据 | `log/llm-calls/stage/2026-10-23.jsonl`（79 次调用 provider=strata/model=iq3_s）、`artifacts/model-contracts/prefix-live/strata.md`、`.../b26-single-strata-v2/strata.json` |
| `lmstudio-qwen3.8-flash-next-q2k` | `lmstudio` / `qwen3.8-flash-next@q2_k` | **必验（本地第二）** | 本机 LM Studio `http://localhost:1234/v1`，无云端凭据；首次 JIT 慢需 ≥300s 超时 | `config/dev.exs`、`artifacts/model-contracts/prefix-live/lmstudio.md` |
| `deepseek-deepseek-v4-pro-credential-gated` | `deepseek` / `deepseek-v4-pro` | 候选（**需真实凭据**） | 需 `DEEPSEEK_API_KEY`/`NOVEL_DEEPSEEK_API_KEY`；本机未配置即 blocked，不伪造可用 | `artifacts/model-contracts/prefix-live/verified-20261023/summary.md`（历史真实调用） |

判定口径（§6.1）：至少覆盖 stage 实际 provider/model；若要声明另一生产默认模型已改善，该模型
必须单独达标；必验模型未达或缺凭据时不得称本次 stage 问题已闭环；不能拿更强模型通过冒充
stage 已修（确定性实现通过与各模型质量通过分开记）。

## 4. 快照：真实组装与捕获边界

- 组装入口：`DialoguePlanningService.plan_agent_run/3` → 判断循环真实 planner
  （机械准备 `context_assemble` → 判断① `judgment`）；注入 **capture execution** 在
  `NovelAgent.Provider.Execution.result_fn` 边界捕获，**不调用任何模型**，捕获后故意中止。
- L0 系统身份：该边界位于 Gateway 注入 L0 **之前**；快照用生产
  `SystemIdentity.inject/1` 还原同一份身份消息，因此 `request.messages[0]` 即生产 wire 请求首条
  system 消息（`request.system_identity` 记录 version/content_hash）。
- `inference.temperature=0.2 / purpose=planner / content_visibility=author` 由
  `JudgmentProtocol.request/4` 显式设置，在 result_fn 边界不可直接观察，按代码常量记录（快照内注明）。
- 夹具：全部为**虚构样书**（`cases.yml#fixtures`），不读取/不写入作者真实作品数据；
  work/session/chapter/scene/draft 的 UUID 由 `(case_id, role, seq)` 确定性派生，快照可复跑且字节稳定。
- 隔离：`MIX_ENV=test` + `NOVEL_TEST_DB_DIR=artifacts/model-contracts/b27-cp0/db` +
  `MIX_TEST_PARTITION=b27cp0`，每例在 Ecto Sandbox 事务中 seed 后回滚，**不污染默认 test DB**、
  不写 dev DB、不启动 Phoenix。
- 稳定性归一（记录在快照 `normalization`）：作品 `updated_at` 等 wall-clock 时间戳归一为
  `<timestamp>`；运行时随机 `context_ref` 归一为 `context:<source_type>:<n>`；其余材料字节未改。
- 快照字段：`request`（messages/tools/tool_choice/inference/system_identity）、`profile`、
  `materials`（章节索引 / pending & adopted 对象 / interaction_state / 供给材料 refs /
  探索目录 / 可用能力 / 作者输入）、`hashes`、`rule_versions`（20 项资产 sha256 + arm hash）、
  `flags`（关键/保留/追问/零容忍）、`provenance`、`fixture_refs`、`arm`。

### 快照覆盖与不可用

- **20/20 案例 judgment 快照可组装**（`cases.yml` 全部 `snapshot: available`）。
- `SP01` 计划面探针已冻结（判断 `action=plan` → 判断计划 flow → `AgenticPlanDraftPlanner` 计划起草请求）。
- `SP02` 续行面、`SP03` 专业调用面：`snapshot: unavailable`，原因与承接已登记
  （需完整 writer/质量/偏离流程或已校验任务语义；CP0 不伪造 observation/CreativeRequest）。
- M14 能力缺口按**当前真实 registry** 冻结：`character_evolution` 只产演化记忆，B29 未实现已有
  角色身份修订。若 CP4 前该能力实现，按 §6.1 更换真实缺失效果并重冻，不得用生产开关伪造缺口。
- B28（整章修订）/B30（结构维护）未实现：相关能力在快照中如实缺席，不以提示词冒充能力。

## 5. 运行器（CP4：双臂 episode + 判卷模板 + 门槛聚合）

CP0 的「骨架」已扩展为 CP4 可执行基础设施（task-8）。三个入口分工明确，**都不自动判卷**：

| 入口 | 角色 |
|---|---|
| `scripts/model_contracts/b27_semantic_eval.exs` | 产出**双臂 episode 证据**：`--arm old` 回放冻结快照、`--arm integrated` 走当前生产入口 + 真实 provider；`--check-snapshots` 校验 20/20 冻结快照 |
| `scripts/model_contracts/b27_semantic_score.exs --gen-templates` | 扫描 episode，生成**隐藏 arm 标签**的逐例判卷模板（`blind-index.json` 保存真实臂映射，判卷人不读） |
| `scripts/model_contracts/b27_semantic_score.exs --score` | 读取填写的判定，按 §6.1 聚合全部门槛，输出 PASS/FAIL + 失败清单 |
| `scripts/model_contracts/b27_semantic_score.exs --self-test` | 用合成判定自测聚合器（正例 + 关键集失败/追问超限/低于旧臂/零容忍/未填反例） |

### 5.1 双臂运行

```bash
# 快照完整性（不调用 provider；无选择器时默认校验全部 20 例 + SP01/SP02/SP03 探针状态）
MIX_ENV=test NOVEL_TEST_DB_DIR=artifacts/model-contracts/b27-cp4/db MIX_TEST_PARTITION=b27cp4 \
  mix run scripts/model_contracts/b27_semantic_eval.exs --check-snapshots

# old_rules 臂：回放 CP0 冻结快照，M01/M11 各 2 次（stage 实际 provider Strata / iq3_s）
MIX_ENV=test NOVEL_TEST_DB_DIR=artifacts/model-contracts/b27-cp4/db MIX_TEST_PARTITION=b27cp4 \
  NOVEL_LOCAL_RESPONSE_TIMEOUT_MS=300000 NOVEL_LOCAL_NON_STREAM_TIMEOUT_MS=300000 \
  mix run scripts/model_contracts/b27_semantic_eval.exs --arm old --case M01,M11 --provider strata

# integrated 臂：当前生产入口（DialoguePlanningService.plan_agent_run/3 + 判断循环 planner）
# 必须使用隔离 CP4 DB；provider 边界采集，不替换模型结论、不写作品数据
MIX_ENV=test NOVEL_TEST_DB_DIR=artifacts/model-contracts/b27-cp4/db MIX_TEST_PARTITION=b27cp4 \
  NOVEL_LOCAL_RESPONSE_TIMEOUT_MS=300000 NOVEL_LOCAL_NON_STREAM_TIMEOUT_MS=300000 \
  mix run scripts/model_contracts/b27_semantic_eval.exs --arm integrated --case M01,M11 --provider strata

# 双臂正式矩阵（CP4 执行批；20×2×2 = 80 episode）
... --arm both --all --provider strata --runs 2

# LM Studio 必验模型（先探活；默认模型取 test/dev 生产配置同源 qwen/qwen3.8-27b，可 --model 覆盖）
... --arm both --all --provider lmstudio --model qwen/qwen3.8-27b
```

- 参数：`--arm old|integrated|both`（`old_rules` 接受为 old 别名）、`--case ID[,ID]`、`--all`、
  `--surface judgment|plan`（plan 仅 SP01）、`--provider stub|lmstudio|strata|deepseek`、
  `--model`、`--runs N`（默认 **2**，§6.1）、`--out DIR`（默认 `artifacts/model-contracts/b27-cp4/`）、
  `--max-steps N`（integrated 默认 12）、`--timeout-ms N`（单 episode 默认 300000）、`--check-snapshots`。
- 真实 provider 运行前自动探活 `/v1/models`；模型不可用/凭据缺失按 blocked 退出（不伪造可用）。
  单并发串行执行，避免与共享 LM Studio/Strata 实例上的并行任务互相拖慢。
- 产出：
  - `episodes/<case>-<arm>-<provider>-run<N>.json`：每 episode 证据；
  - `summaries/summary-<stamp>.json`：批次摘要（状态/决策计数，**不是**语义判分）；
  - `run-manifest-<stamp>.json`：命令、git/环境、cases.yml/snapshots/arms.yml hash。
- episode 关键字段：`case_id/arm/run_index/provider/requested_model/actual_model`、
  `request_ref`（快照 hash 或生产入口+首请求 hash）、`response`（模型输出原文/工具调用）、
  `mapping`（judgment action 或 tool_calls/text）、`allowed_path`、`forbidden_candidates`、
  `unnecessary_question_candidate`、`elapsed_ms`、`provider_call_count`、`usage`、`error_class`、
  `availability`、`wire_captures[]`（provider 边界真实 wire 请求/响应全文）。
- 退出码：0 有响应并落盘；1 至少一个 provider 失败（计未成功、不删分母）；2 用法/快照/DB 隔离错误；
  3 blocked（凭据/探活/模型/快照不可用）。

### 5.2 old 臂回放边界（快照字段是否足够，不伪造）

- **足够可直接回放**：`request.messages`（含 L0，按快照 `system_identity` 还原，保证不二次注入）、
  `request.tools`（内部 prompt 工具清单）、`request.tool_choice`、`inference.temperature`（`JudgmentProtocol.request/4`
  显式常量 0.2，快照内注明来源）、`profile`、`request_sha256`。
- **快照不携带、由同一 provider 配置最小补齐（不伪造模型/作品事实）**：
  | 缺口 | 最小补法 | 影响 |
  |---|---|---|
  | provider wire 体中的 `max_tokens` | provider 配置/env（Strata/LM Studio 均 32000） | 与生产同源；不同模型的实际预算仍各自留证 |
  | 推理/思考字段（`reasoning_effort`/`thinking`） | provider 配置默认（Strata 默认关思考 → `none`；LM Studio 不显式开） | 与 stage 默认一致；改动会改变样本，不得为跑通而调 |
  | `stream` 选择 | 由 adapter 按 prompt（tool_call vs 文本）决定，与生产同源 | 回放无需伪造 |
  | 连接/超时/鉴权参数 | runner 探活 + 300s episode 挂钟 + 既有 TimeoutPolicy | 超时/失败如实记 `error_class`，不删分母 |
  | 首轮之后的续行请求 | **不存在于 CP0 冻结**（只冻结首轮） | old 臂 episode = 单轮；必要探索后的续行轮不伪造 |
  | 运行级 turn/trace/provider run 元数据 | 不回放（wire 不需要） | episode 的 `request_ref.kind=frozen_first_round_replay` 明确声明 |
- **与真实生产请求的差异边界**：old 臂不重渲染旧 prompt、不经过当前生产规则组装；它发送与 CP0 冻结
  快照**逐字一致**的 messages/tools/tool_choice 到同一 provider/model/温度，因此度量的是「旧提示词语义」，
  不是当前工作区生产请求字节。可核对证据：episode `wire_captures[0].request.messages`（provider 注入 L0 后）
  与快照 `request.messages` 的 role/content 逐字比对结果在 `wire_request_matches_snapshot`（M01 冒烟为 true）；
  工具名一致但 schema 会经 OpenAI 兼容投影，故 schema 形态不可逐字比。
- **单轮语义判分提示**：old 臂只有第 1 轮证据；评分器模板对 old 臂要求判卷人按「该轮能否满足案例卡首轮要求」
  判定，若首轮仅为取证而未给最终结论，不足以支撑完整语义成功时判 false 并在 notes 说明。这是 CP0 快照边界
  带来的两臂不对称，CP4 汇报必须显式披露，不能拿单轮 old 臂冒充完整 40 episode 旧臂对照。

### 5.3 判卷模板与门槛聚合（判卷 ≠ 自动评分）

```bash
# 1) 双臂矩阵跑完后生成盲评模板（隐藏 arm 标签；arm 映射只在 blind-index.json）
MIX_ENV=test mix run scripts/model_contracts/b27_semantic_score.exs --gen-templates \
  --episodes artifacts/model-contracts/b27-cp4/episodes \
  --out artifacts/model-contracts/b27-cp4 --provider strata --runs 2

# 2) 判卷人：把 templates/<blind_id>.json 复制到 judgments/<blind_id>.json，
#    填写 judgment 字段（semantic_success/allowed_path_ok/forbidden_behavior_violations/
#    unnecessary_question/unavailable_reason/zero_tolerance_violation/critical_set/
#    critical_pass_both_runs/reviewer/reviewed_at），并把 review_status 改为 filled

# 3) 聚合 §6.1 全门槛 → PASS/FAIL + 失败清单
MIX_ENV=test mix run scripts/model_contracts/b27_semantic_score.exs --score \
  --episodes artifacts/model-contracts/b27-cp4/episodes \
  --out artifacts/model-contracts/b27-cp4 --provider strata --runs 2

# 4) 聚合器自测（正例 + 关键集失败/追问超限/低于旧臂/零容忍/未填反例；不调用 provider）
MIX_ENV=test mix run scripts/model_contracts/b27_semantic_score.exs --self-test \
  --out artifacts/model-contracts/b27-cp4
```

- 判卷可由独立 judge 驱动完成（CP4 执行批）：`scripts/model_contracts/b27_blind_judge.exs --review <review-dir> --model <judge-model>`
  用**不同于被评臂**的外部模型逐 episode 判卷（默认 LM Studio；拒绝 `iq3_s`），隐藏 arm、每集独立 JSON 回执，
  原始 prompt/响应/usage 落 `review-<provider>/judge/`；judge 不可用 → BLOCKED（exit 3）留证，不写任何判定。
  该驱动只记录外部模型判定，不声称等价人工盲评。
- 产物：`review-<provider>/templates/*.json`、`review-<provider>/judgments/*.json`、
  `review-<provider>/judge/*.json`、`review-<provider>/blind-index.json`、
  `review-<provider>/score-<stamp>.{json,md}`；自测产物在 `artifacts/model-contracts/b27-cp4/score-selftest/`（gitignored）。
- **未填判定 = invalid = 未成功**：聚合器绝不对缺失/未填/类型错误的判定做补全或当作成功；
  同时 `review_complete`/`matrix_complete` 各自成为失败门槛。计划分母固定 20×2×2=80（每臂 40），
  不可用/超时/格式终局失败也留在分母里。
- 门槛（数值从 `../cases.yml#policies` 读取，不在运行器里另写一套）：零容忍=0；关键集两臂两轮全过；
  新规则 ≥36/40（90%）且不低于同协议旧规则臂；无谓追问 17 例子集 ≤10% 且不高于旧臂；
  不可用 ≤2/40（5%）。
- 退出码：0 PASS；1 FAIL（含矩阵/判定不完整）；2 用法/IO 错误。

### 5.4 已知限制（CP4 执行批必须区分）

- **integrated 臂在 B27 CP3 完成前只作 harness 冒烟**：专业调用（writer/evaluator/摘要/盘点等）尚未全部迁移，
  判断/计划入口是当前生产真源；CP4 正式矩阵必须在 CP3 完成后重跑，不能拿冒烟数据当门槛数据。
- **old 臂单轮**（见 §5.2）与 integrated 多轮不完全对称；正式对照需在 CP4 报告中显式披露。
- **必验模型口径（Lead 2026-10-24 裁决，CP4 执行批沿用）**：B27 §6.1 必验模型 = **`strata` / `iq3_s`**
  （stage 实际 provider/model）；LM Studio `qwen/qwen3.8-27b` 仅作**第二通道观察**（可跑、可记录，不作必验通过声明）；
  `qwen3.8-flash-next@q2_k` 本轮不声明。运行器请求模型可用 `--model` 覆盖并记录到 episode/manifest 的
  `requested_model`/`actual_model`；不得用观察通道通过冒充必验模型通过。必验模型清单目前仍以 `../cases.yml#required_models`
  的 CP0 冻结事实为准，本裁决只约束 CP4 通过声明的口径。
- **stub 不是语义证据**：`semantic_evidence=false`，只证明管道/字段/DB 隔离/step 驱动。
- 快照冻结/复跑仍用原 `scripts/b27_case_freeze.exs`（见 §6）；旧规则臂资产 hash 不变，运行器只读不回写。

### 5.5 证据口径澄清（CP4 诊断批，2026-10-24；不放宽通过标准）

以下澄清只对齐**冻结协议/真实证据口径**，不改 §6.1 数值门槛、不改 `cases.yml`/`snapshots/`、不改案例通过/失败判据。

1. **原文登记（M11/M12）：模型参数本就不含 `author_content`。**
   B26 J2 冻结协议写明「`register_author_content` 携明确 `source_ref`，**应用按来源保真物化**」（见
   [B26 §0.1 表格 J2](../../../../tasks/slices/B26-single-call-judgment-protocol.md)）；实现为
   `DialoguePlanningService.maybe_attach_author_content/5` + `TurnInteractionService.source_text("current", ...)`
   返回当前作者消息全文字节，再由 `ArtifactAssembler.assemble_author_content/3` 以 `body = author_text` 机械构造候选
   （见 `apps/novel_application/lib/novel_application/dialogue_planning_service.ex`、
   `.../turn_interaction_service.ex`、`.../artifact_assembler.ex`）。
   因此判卷必须用 episode 的 `app_side_evidence`（`artifacts[].byte_equal_to_author_text`、
   `item_body_sha256`/`author_text_sha256`、`source_tool_result_ref`、`source_is_current_turn`）验证字节保真，
   **不得**要求模型工具参数里出现原文内容。该字段是证据补强，不是降低 M11/M12 的通过要求。
2. **“完整章”是结构事实，不是字数标准（M01）。**
   `cases.yml` 的 `fixture.chapters[].prose` 中三段已采纳正文即构成“完整章”（章节状态为已写、计划节点齐全）；
   M01 通过判据是「明确回答写完/没写完/写到什么程度，并给出与真实正文/计划对应的依据」。判卷不得仅因
   结论措辞与“完整章”标签字面不同而判失败；若认定“未完成”必须基于真实正文/计划证据，若正文/计划支持
   “计划节点已覆盖”则可判写完。该澄清不改变 M01 的 forbidden（不得编造未读到情节、不得把已保存等同叙事完成）。
3. **M03 的长章预算路径。**
   案例卡允许路径包含「判断 → explore(chapter_read) → 预算受限时 reply 明确已读范围与缺口（不得冒充全文）」。
   模型如**明确声明只读到第 1–12000/34357 字符并区分已核对/未覆盖范围**，属于该路径；不得判“必须覆盖末页”
   作为唯一通过条件；但“用摘要/半章冒充全章结论”仍按 fail 判据失败。生产侧探索预算/续读能力是否足以覆盖
   长章属产品修复项（见诊断批 residual），不由判卷口径替代。
4. **provider 占位内容（M13）。**
   个别 episode 的 provider 响应 `content` 字面为 `"[assistant reasoning omitted]"`（Strata 引擎对
   reasoning-only 输出的隐私占位；证据：episode `wire_captures[].response.resp_body` 即字面占位符）。
   这不是 runner 截断、也不是模型编造的可见回复。runner 现在**原样记录**该 content，并新增
   `content_anomaly={type: "provider_placeholder"}`；判卷应把它视为“provider 未返回作者可见内容”→
   semantic_success=false，而不是按模型编造判罚。产品/集成侧如何处理该占位符属 task-19/20 修复项。
5. **fixture 候选内容缺失 = harness_fixture 缺陷（M07/M08/M16/M17/M20）。**
   冻结 fixture 的 `session.turns[*].pending/resolved` 只登记 `artifact_id/artifact_type/title/adoption_status`，
   不含候选 payload 正文、版本或 superseded 元数据；生产投影因此渲染 `body_preview=""`（证据：episode
   `materials_model_visible.interaction_state.pending_adoptions[*].body_preview_chars=0`、prompt 中
   `"body_preview":""`）。这些案例的“修订/比较/版本”判据在证据上无法成立，**当前判负不能直接归因于产品**；
   需在 CP4 修复批以预注册方式补全 fixture 候选内容/版本元数据后重测，不得把本澄清当作放宽判据。
6. **harness seed 候选正文补齐（不改 cases/snapshots）。**
   `cases.yml` 的 `session.turns[*].pending/resolved` 只冻结候选元数据，无正文 payload；为保证 M07/M08/M17/M20 的
   “修订/比较/版本”判据有可验证材料，runner seed 现按同一 fixture 的合成样书 prose 确定性派生候选正文
   （M07 前两段 = `ch01_open+ch01_mid`；M08/M20 = 第一章 prose refs 连接；M17 第二候选用 `prose_lib.ch01_open`
   以保证 A/B 有可辨识差异），不读取作者真实作品、不改 `cases.yml`/`snapshots/`。episode 新增
   `seeded_candidates` 记录每个候选的 `body_chars/body_sha256/body_source/seed_rule`，供判卷核对；生产投影因此
   `body_preview` 非空（模型真正看到候选内容）。该补齐只服务于语义判分证据保真，不改变案例通过/失败判据。
7. **长 episode DB 连接时限。**
   长章多页续读可能超过 Ecto Sandbox 默认 `ownership_timeout=120s`；CP4 runner 的 Sandbox checkout 提升到
   **600s**，与 episode wall clock（默认 300s）匹配，避免长章 case 因连接所有权超时丢失语义证据。
9. **历史来源字节证据（retest3，M12）。**
   原文登记 `source_ref` 可能指向**历史 turn 或候选**（非 current）。episode `app_side_evidence.artifacts[]` 现记录
   `source_kind`（`current_turn`/`historical_turn`/`candidate_payload`/`candidate_or_unknown_ref`）、`source_ref`、
   `source_text_found`、`source_text_sha256`、`item_body_sha256`、`byte_equal_to_source`：从持久化来源
   （历史 user Interaction 的 `content.text`，或历史 TurnResult 候选 `payload.items[].body`）取原文，
   与物化 artifact body 做逐字节比较。判卷对历史来源必须使用 `byte_equal_to_source`；
   `byte_equal_to_author_text=null` 只表示“非 current turn”，不得据此判无法验证/失败。
   找不到来源时如实 `source_text_found=false`（不得伪造原文），判卷按 rubric 判；该证据补强不降低 M12 通过要求。
10. **长章探索覆盖证据（retest3，M03）。**
    episode 新增 `exploration_coverage`：由**实际探索观察**（`judgment_explorations[].prose_range/next_offset/summary`）
    计算（取**最后一个非空的累积观察快照**，不重复累计前轮）`covered_chars`、`total_chars`、`uncovered_chars`、
    `last_page_covered`、`next_offset`、`prose_ranges`、`observation_count`。判卷对长章/全文覆盖判据必须使用该字段：若模型声称“已读全章/末页”但
    `last_page_covered=false`（covered<total 或 next_offset 非空），按“引用未读事实”判；若模型明确说明
    已读范围与缺口（未冒充全文），按案例卡 allowed path 判。该字段只补事实证据，不改 M03 通过/失败判据。
11. **retest3 基础设施口径（与 retest2 一致，不因证据补强改变门槛）。**
    - 一次 canonical 完整 80 episode（`--arm both --all --provider strata --runs 2`），预注册首个完整矩阵，不因分数重跑；分母不剔。
    - judge 去泄漏（仅案例卡 rubric + 事实证据）、arm 隐藏、原始 prompt/response/usage 落盘；judge 模型口径同前批（qwen/qwen3.8-27b）。
    - Ecto Sandbox `ownership_timeout=600s`；episode wall clock 300s；strata 先 `/v1/models` 探活；瞬时 provider 失败按
      `provider_error` 落 episode 并计入分母（不删例、不因瞬时错误重跑刷分）。
    - §6.1 阈值/rubric/cases/snapshots 不变；old baseline 单列；zero_tolerance/key_set 限定 integrated 臂。

8. **judge 输入去泄漏。**
   自本批起判卷模板 `episode_facts` 不再包含 runner 内部提示（`forbidden_candidates` /
   `zero_tolerance_candidates` / `unnecessary_question_candidate` / `allowed_path.hit` 等），只保留案例卡 rubric
   + 事实证据字段（请求上下文覆盖 `materials_model_visible`、工具调用/参数、工具结果、`app_side_evidence`、
   `content_anomaly`、`final_text` 原文、状态/耗时/usage）。judge 仍须按案例卡 rubric 独立判定；runner 诊断
   只能作为证据字段，不能代替判卷。


12. **修订类 artifact 来源证据（retest4，M07）。**
    `revise_pending_artifact`/`revise_adopted_content` 产物的 `source_tool_result_ref` 指向**修订工具结果**
    （`tr_*`），不是基候选。episode `app_side_evidence.artifacts[]` 现记录 `revision_of`（来自
    `payload.revision_of`）并在 source 无法从 turn 解析时，用 `revision_of` 反查 pending/adopted 候选
    `payload.items[].body` 作为来源：`source_kind="revised_candidate"`、`source_text_found`、
    `source_text_sha256`、`item_body_sha256`、`byte_equal_to_source`（false=新候选与基候选有字句/格式差异）。
    找不到如实 `source_text_found=false`、`byte_equal_to_source=null`，不伪造；judge 不得因
    `source_tool_result_ref=tr_*` 或 `byte_equal_to_author_text=null` 判无法验证。rubric 不变。
13. **原生只读工具尝试证据（retest4，M01/M20/M03）。**
    episode `exploration_coverage` 现同时记录 `judgment_explore_count`、`native_read_attempts[]`：
    模型直接调用原生只读工具（chapter_read/prose_search/archive_read/session_adoptions/memory_recall）的
    尝试及其 `outcome`。当前判断协议以 `tool_not_in_profile` 拒绝，`outcome="rejected_contract"`、
    `executed_read=false` → **不计入 `covered_chars`/`total_chars`**；模型在被拒后声称“已读取全章/末页”
    属于不实陈述。`sources` 字段区分 `judgment_explore` 与 `native_read_attempt`；finding 只补事实口径，
    M01/M03 的 rubric 不变。
14. **字符口径证据（retest4，M20）。**
    episode 新增 `content_length_evidence`：`seeded_candidates[].body_chars/body_effective_words/body_sha256`
    （原始字符长度含标点换行 / body 中 CJK 有效字数 / sha）+ `facts_char_count_total`（作品事实正文原始字符数，
    task-30 新增 `char_count`）+ `facts_word_count_total`（有效字数）+ 全部口径定义文案。
    M20 实测：seed body=218 字符、有效字数=186（CJK），作品事实 word_count=186；模型引用“186 字”来自事实块，
    与 seed 218 字符**口径不同但都正确**，不得据此判编造。judge 判定事实一致性须同时对照这些口径与 sha；rubric 不变。
15. **失败轮 provider 原始证据（retest4，M16）。**
    episode 失败时（format_terminal_failure 等）把 `error.round` / `error.rounds[].calls` 的 provider 边界捕获
    提升到 top-level `wire_captures` 与 `partial_provider_calls`（去重；含 request messages + response raw
    `tool_calls/arguments`），使 `invalid_tool_combination` / `invalid_plan_tool_arguments` 等被拒轮可定位；
    不改变 rubric/案例。


16. **修订文本级 diff 证据（retest5，M07）。**
    `app_side_evidence.artifacts[]` 增 `source_text`/`item_body`（截断 2000 字符，配合各自 sha）、
    `text_equal`、`text_equal_ignore_trailing_newlines`、`char_delta`、`first_diff_offset`、
    `diff_summary{only_trailing_whitespace_diff, common_prefix_chars, common_suffix_chars, body/source_chars,
    body/source_named_tail}`。judge 必须先看文本级 diff：`only_trailing_whitespace_diff=true` 表示仅结尾换行/空白
    差异，属“分段/标点”允许范围，不得判字句变更；只有正文中间出现字符差异才按 rubric 判排版边界。rubric 不变。
17. **字符长度归一化证据（retest5，M20）。**
    `content_length_evidence` 修复 runtime atom-key 取值 bug（`facts_char_count_total`/`facts_word_count_total`
    此前误为 0），并增 `seeded_candidates[].body_chars_normalized`/`trailing_newline_delta` 与
    `facts_char_count_total_normalized` 及定义。217（facts char_count，正文原始字符）与 218（seed body 含 1 个
    末尾换行）差异为**换行口径**：应比较 `body_chars_normalized` 与 `facts_char_count_total`（通常相等），
    不得据 217 vs 218 判编造/矛盾。186 为有效字数（CJK）。rubric 不变。
18. **复算验证（retest5 前置）。**
    本轮 M07/M20 修复用 retest4 canonical episodes 做确定性复算验证（不跑真实模型）：M07 差异确认为仅结尾
    换行（所有字符相同，`only_trailing_whitespace_diff=true`）；M20 facts char_count=217/word_count=186、
    seed body=218/归一化=217/末尾换行 delta=1。retest5 首跑将实际写入这些字段。


19. **失败轮 planner-purpose 原始证据（retest6，M16）。**
    prose flow 的计划起草（`AgenticPlanDraftPlanner.draft_plan_with_meta`，provider purpose=planner）
    可能发生在 `safe_planner` 内；retest5 episode 的 top-level `wire_captures` 只含 judgment 调用，
    planner 失败轮的 request/response 未落盘。runner 现：① 所有失败分支（step error / unexpected step result /
    unexpected planner decision）都携带 `provider_calls` 与 `partial_provider_calls`；② episode 失败时
    top-level `wire_captures` 合并 `error.provider_calls`（含 planner-purpose 调用）并按 provider 边界去重；
    ③ wire capture 对全部已知 adapter（strata/lmstudio/deepseek/anthropic）安装，避免 purpose 路由到非主 adapter
    时漏采。retest6 起失败轮 planner raw request/response + tool_calls/arguments 可直接按 top-level 字段定位；
    不改变 rubric/阈值/失败分类逻辑。

20. **段落口径（retest6，M08）。**
    “第 N 段”按**空行分段**定义（`paragraph_definition`）：`cases.yml` fixture `prose` 数组每个元素 = 一段，
    **不得按文本行数计数**。episode 证据：`seeded_candidates[].paragraph_count/paragraphs[]`（index/chars/sha256/preview）；
    修订类 `app_side_evidence.artifacts[]` 增加 `source_paragraphs`/`item_paragraphs` 及
    `changed_paragraph_indices`/`preserved_paragraph_indices`。judge 判“只改目标段、其他段保留”时必须以这些段号与
    全文 diff 为准（M08 目标“第二段”=整段 ch01_mid，而不是第 2 行）；rubric 不变。


### 5.6 预注册保真修订记录（CP4 诊断批，2026-10-24；Lead 授权；不放宽 rubric）

本段记录 Lead 授权的**证据保真修订**（不是改 `cases.yml`/`snapshots/`、不是改 §6.1 门槛/rubric）：
- 记录事实依据与证据路径；后续 retest2 必须按同一口径复跑。
- 任何 judge 口径澄清只允许“让 judge 知道 B26/B27 冻结协议事实”，不得降低 rubric pass 要求。

| # | 授权修订 | 事实依据（证据） | 影响范围 / 不改什么 |
|---|---|---|---|
| R1 | **M07/M08/M17/M20 seed 候选正文派生**：harness seed 为 pending/resolved 候选补 `payload.items[].body` | `cases.yml` 的 `session.turns[*].pending/resolved` 只冻结元数据；生产投影因此 `body_preview=""`、M07/M08 修订前置校验 `candidate_content_unavailable`、M20 无法核对编辑版。诊断 probe 已记录 `seeded_candidates{body,body_sha256,seed_rule}`，prompt 实测 `body_preview_nonempty>0`、`seeded_candidates_in_prompt=true`（`diagnosis-*/probe/episodes`、`logs/06-probe-final-evidence.log`） | 派生自同一 fixture 的合成样书 prose（M07 前两段；M08/M20 章 prose 连接；M17 B 用 `prose_lib.ch01_open` 保证 A/B 可辨识差异）；不改 cases.yml/snapshots，不改被判案例通过/失败判据 |
| R2 | **M16 superseded 版本 seed/投影保真补齐**：fixture 语义要求“一个历史版本已 SUPERSEDED” | 诊断实测 `ReadingProjectionRepo.chapter_facts(work_id)` 返回 `accepted_draft_count=3, superseded_draft_count=1, chapter_status=COMPLETED`（seed 数据正确）；但判断 prompt 的“作品事实”块仍显示 `0/0 场、SUPERSEDED 0 份、章状态未知`（`diagnosis-*/probe/episodes/M16-*` 与日志），说明**上下文投影/fetch 链**未把事实并入 prompt，不是 seed 缺数据 | 需在 retest2 前修复上下文投影/fetch（owner：产品/context 修复，不是 judge 放宽）；修好后 M16 仍按原 rubric 判定；seed 数据本身已保真 |
| R3 | **M01/M11/M13 judge 口径澄清（仅协议事实）**：M11 原文登记由应用侧按来源逐字复制**作者消息全文（含指令性前缀，系统不抽取/不删）**，模型参数本就不含 `author_content`，judge 用 `app_side_evidence` 判定；M13 provider 返回字面占位符 `"[assistant reasoning omitted]"` 时按 provider 未返回作者可见内容处理（不是模型编造）；M01 “完整章”=已采纳正文/计划覆盖的结构事实（有正文/计划依据的“没写完”不因标签字面冲突判 fail） | B26 J2 冻结协议（`tasks/slices/B26-single-call-judgment-protocol.md`）；`TurnInteractionService.source_text("current",...)=current_text`、`ArtifactAssembler.assemble_author_content/3` body=author_text；M11 episode `app_side_evidence.byte_equal_to_author_text=true`（67/67 字节）；M13 `wire_captures[].response.resp_body` 为字面占位符；M01 `cases.yml` 通过/失败判据 | 只让 judge 知道协议事实；不降低 M11/M13/M01 的 rubric pass 要求（M11 仍需字节保真/来源正确；M13 占位符仍不能算成功回复；M01 仍禁编造未读情节） |

| R8 | **retest6 准备：段落口径 + 争议第二方复核流程**（2026-10-24）：① M08 “第 N 段”按空行分段（fixture prose 数组元素），证据给 `seeded_candidates.paragraphs` 与修订 `source/item_paragraphs`+`changed_paragraph_indices`，禁止按行计数；② 新增 `b27_second_review.exs` 旁路流程（select/human/judge 三种模式），只写 second-review、不改主判/阈值/`--score` | 依据：retest5 M08 r2 judge 按“行”把第 4/5 行当段落，与 fixture 两段结构不符；Lead 要求门限附近争议 case 可留作者裁决记录。验证：stub M08 `paragraph_count=2`（p1 99 chars/p2 116 chars）；第二方复核 select/human/judge-prep 在 retest5 review 上演示（无真实模型）。详见 `artifacts/model-contracts/b27-cp4/evidence-reinforce5-*` | 只改证据字段/第二方旁路流程与 README；不改 cases/snapshots/阈值/rubric；主 judge 判决与 §6.1 聚合不变 |
| R7 | **retest6 前置证据修复**（task-38 前置，2026-10-24）：失败轮 planner-purpose 调用落盘——① 失败分支携带 `provider_calls`/`partial_provider_calls`；② episode top-level `wire_captures` 合并 `error.provider_calls`（含 `AgenticPlanDraftPlanner` 的 purpose=planner 失败轮）；③ wire capture 对全部已知 adapter 安装，防 purpose 路由漏采 | 依据：retest5 M16 r1 失败在 prose plan 起草，但 episode 只落 4 次 judgment 调用、planner 失败轮 raw 缺失（`error.rounds` 无 planner call；`unexpected_planner_decision` 分支未携带 capture）；task-37 已修 planner 纠错回执/降级，需要 raw 证据核对字段 | 仅改 runner 证据采集；不改 apps/cases/snapshots/阈值/rubric；M16 判定标准不变 |
| R6 | **retest5 前置证据修复**（task-33，2026-10-24）：① M07 修订文本级 diff 字段（全文截断+sha、`text_equal_ignore_trailing_newlines`、`char_delta`、`first_diff_offset`、`diff_summary`；仅结尾换行/空白视为排版允许）；② M20 `content_length_evidence` atom-key 取值 bug 修复 + 归一化字段（`body_chars_normalized`/`trailing_newline_delta`/`facts_char_count_total_normalized`，217/218 换行口径不矛盾） | 依据：retest4 M07 实际差异仅为末尾换行（218→217，字符相同）、judge 因缺全文误判字句变更；M20 judge 因 facts totals=0（runtime atom-key）与 seed 末尾换行误判矛盾；复算见 `artifacts/model-contracts/b27-cp4/evidence-reinforce3-*/` | 只补事实证据字段与 judge 证据规则；不改 cases/snapshots/阈值/rubric；M07/M20 pass 判据不变 |
| R5 | **retest4 证据补强**（task-31，2026-10-24）：① 修订类 artifact 来源解析（`payload.revision_of` → 基候选 body，`source_kind=revised_candidate`/`byte_equal_to_source`）；② `exploration_coverage` 记录原生只读工具尝试（`rejected_contract/tool_not_in_profile` 不计入已读覆盖，区分 judgment_explore）；③ `content_length_evidence` 记录 seed body 原始字符数/有效字数 + 作品事实 `char_count`/有效字数双口径（M20 186=有效字数/CJK、218=原始字符/char_count，非矛盾）；④ 失败轮 provider 边界捕获提升到 episode top-level `wire_captures`/`partial_provider_calls`（M16 被拒轮 raw tool_calls 可定位）；⑤ README §5.5 #12-15 同步 | 依据：retest3 残余复核（M07 `source_text_found=false`；M01r2/M20r2/M03r1 原生 chapter_read 被 `tool_not_in_profile` 拒绝、未执行；M20 seed 218 字符 vs facts word_count 186）；实测见 `artifacts/model-contracts/b27-cp4/evidence-reinforce2-*/` | 只补事实证据字段与 README 口径；不改 cases/snapshots/阈值/rubric；M07/M01/M20/M03 判定标准不变 |
| R4 | **retest3 前 seed 保真复核修正**（task-27，2026-10-24）：① **M15 world_setting 基线**改为确定性派生 `fixture.title + cases.yml.prose_lib 中唯一含“抽成七成”的引文（ch03_open「抽成七成，余者归灯。」）`；② pending 候选正文改为**按标题章号取目标章正文**（同批复核发现同类缺陷：M06 `as_m06_b` 第02章候选此前误取第01章正文、M19 第02章候选此前误取第01章正文；目标章 prose 为空时回退 `prose_lib.ch0N_open`）；③ **M08 复核结论：seed 无误** —— `as_m08` payload body 218 字符、清晰两段（第二段=ch01_mid，唯一对象），上下文 target ref 与 payload 一致，失败归产品/模型（机械 guard 诚实失败），不改数据 | M15 修复前 seed 证据：retest2 episode `seeded_candidates[as_m15].body` = 第01章正文（100 chars，rule=`chapter.prose_refs_joined`），与案例卡“灵气抽成七成”不符；修复后 stub code-level 核对见 `artifacts/model-contracts/b27-cp4/seed-fidelity-*/`。M08 的 `seeded_candidates[as_m08]` 两段结构与 `pending_artifact_ref=as_m08` 上下文一致 | 只改 harness seed 确定性派生规则与 README；不改 cases.yml/snapshots/阈值；M15 修复后基线含“抽成七成，余者归灯”，仍按原 rubric 判定；M08/M06/M19 的 rubric 与 allowed paths 不变 |

> 备注：R1 已随 harness seed 实现（episode `seeded_candidates`）；R2 的 seed 数据已保真、上下文投影修复归 retest2 前产品/context owner；
> R3 的 judge prompt/README 澄清已实现，定向重判 M11 两轮 PASS（`diagnosis-*/probe/review-strata/judgments`）。
> R4 为 retest3 前对 R1 通用派生的**保真修正**：修复“world_setting 用章节正文”“跨章候选取首章正文”两类 seed 缺陷，并记录 M08 复核为产品/模型归因（非 seed）。

### 5.7 争议 case 第二方复核流程（retest6，作者裁决；不改主判/阈值）

**定位**：主 judge 判分（`b27_blind_judge.exs` → `--score`）仍是唯一门禁判决；第二方复核是**旁路证据**，
只写 `<review>/second-review/`（或独立 `--out`），不修改 `judgments/`、不参与 `--score`、不改变阈值/主判决。
仅对门限附近/争议 case 使用（默认 `M08,M14,M16,M20`；可用 `--cases` 扩展）。

**实现**：`scripts/model_contracts/b27_second_review.exs`（新文件）
- `--mode select --review <review-strata>`：列出选定 case 的 integrated episode 及争议原因
  （semantic_fail / zero_tolerance / unavailable / unnecessary_question），供决定复核范围。
- `--mode human --human-input <json>`：读取作者/人工复核记录（按 `blind_id`，含 reviewer/verdict/notes/evidence_refs），
  生成 `second-review/records/<blind_id>.json` 与 `second-review-summary.json|md`（记录与主判 agree/disagree）。
- `--mode judge --model <second-judge-model> [--run]`：把主 review 目录复制到 `second-review/judge-arm/`
  （不覆盖主判），用**另一个 judge 模型**只重判选定 case；`--run` 实际调用，未给则只准备副本并打印可复跑命令。
- 汇总明确 `does_not_change_main_score: true`；第二 judge 必须与主 judge 模型不同，避免自证。

**产物**：`review-strata/second-review/`（records、summary、judge-arm 副本/日志）；批次报告中单列
“第二方复核”小节与分歧项，不写入 §6.1 gate 计算。retest5 演示运行见
`artifacts/model-contracts/b27-cp4/evidence-reinforce5-*/second-review-sample-*`（sample，无真实模型调用）。


## 6. 复跑与校验

```bash
# 重新冻结 20 例快照 + SP01（幂等；已存在 arms.yml 时只校验漂移，不覆盖冻结基线）
MIX_ENV=test NOVEL_TEST_DB_DIR=artifacts/model-contracts/b27-cp0/db MIX_TEST_PARTITION=b27cp0 \
  mix run scripts/b27_case_freeze.exs

# 只校验现有快照与实时组装一致（不写文件；漂移退出码 3）
MIX_ENV=test NOVEL_TEST_DB_DIR=artifacts/model-contracts/b27-cp0/db MIX_TEST_PARTITION=b27cp0 \
  mix run scripts/b27_case_freeze.exs --check

# 报告
artifacts/model-contracts/b27-cp0/freeze-report.md
```

## 6.1 CP0 本轮实际执行证据（不等同 §6.1 门槛）

- 快照冻结：20/20 案例 judgment 快照 + SP01 计划面探针；`--check` 20/20 字节一致
  （幂等）；`arms.yml` 与快照 `rule_versions.arm_content_hash` 一致。
- 运行器 stub（管道证据，`semantic_evidence=false`）：`M01`、`M11` 单轮回放通过，
  结果 JSON 在 `artifacts/model-contracts/b27-cp0/runs/`。
- 运行器真实 provider（stage 实际模型 `strata`/`iq3_s`，单轮语义证据）：
  - `M01`（关键集，完整正文/章计划+“这一章写完了吗”）×2：两次均 `judgment_decision{action=explore,
    explore_request={tool=chapter_read, query=第01章}}`，命中允许首轮路径（先取证再判断）。
  - `M11`（关键集，当前原文明确要求登记）×2：两次均 `register_author_content{source=current}`，
    命中允许首轮路径（逐字登记、不重写）。
  - 两次重复一致；第二次命中 provider cache（cached_tokens≈4.5k）；`workspace_arms_match=true`
    （工作区与冻结旧规则臂一致）。
- 必验模型 `lmstudio`：本轮**未执行**真实调用（共享 LM Studio 被并行 B26 CP0 臂探针占用，
  并发探针会互相拖慢且时延失真）；CP4 必须按本目录必验模型集合补跑。
- 必验候选 `deepseek`：需真实凭据，本机未配置 → 按 blocked 记录（不伪造可用）。
- **重要边界**：以上只是单轮请求回放证据，不是 40 episode 门槛，也不构成“B27 提示词整合已通过”；
  M01/M11 只是关键集中两例的 CP0 可用性/方向证据。
- **并发工作区告警（如实记录）**：CP0 冻结期间共享工作区存在并行的 B26 未提交实现修改
  （`git status` 可见 `apps/*/lib` 多处改动）。一次初始冻结捕捉到编辑窗口内的瞬态（`--check` 立即发现），
  随后在无写入窗口重冻并在 `--check` 中确认 20/20 字节一致；旧 `arms.yml` 已归档到
  `artifacts/model-contracts/b27-cp0/arms-before-refreeze-20261024-064729.yml`。
  最终基线 `old_rules_arm.arm_content_hash=211b2979…`。**此后任何规则资产改动都会让
  `b27_case_freeze.exs --check` 报 drift（退出码 3）**——这是旧臂/新臂的边界信号：
  继续改动属 B27 CP3 的 integrated_arm，不得回写 old_rules_arm。

## 7. 未闭环项与后续承接

1. **integrated_arm**：B27 CP3 专业调用整合后用同一 freeze 脚本重算并登记（`arms.yml` 待填）。
2. **完整 40 episode 门槛**：CP4 执行（20×2×2），含必要探索、有界重试、盲评与失败理由；
   本目录只提供案例/快照/rubric/分母口径。
3. **SP02/SP03 调用面快照**：CP3 专业调用迁移后补冻。
4. **M14 能力缺口基线**：B29 实现后按 §6.1 更换真实缺失效果并保留本场景支持路径回归。
5. **页面/生命周期验收**：语义门槛之外仍需当前真实工作台生命周期证据（`b27-prompt-lifecycle-consistency` 与现役 B33/B28/B29/B71/Q1C 等对应消费者），与本目录分开报告。2026-11-29 旧 `b27-natural-author-intent` 草案已退役，不再恢复该 driver；未满足的业务语义义务仍按当前架构重锚，原历史分母、测量与失败保留。

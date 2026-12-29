# B71 · 协议复核与多轮压缩

[总任务](../B71-provider-message-fidelity.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

### B71 收口剩余（实模/G6/CP5）当前执行条件（2026-11-07）

- **作者选择**：2026-11-07 作者选择 C——下一主线聚焦 B71 收口剩余（实模/G6/CP5）。
- **只读探测（2026-11-07）**：Strata App 在线（`127.0.0.1:47831`），当前 `/v1/models` 只提供 `q2_0`（Qwen3.8-Flash-Next Q2_0）；CP3b/CP4b-2 预注册场景冻结的是单槽 `iq3_s`（`artifacts/model-contracts/b71-cp1/scenario-preregistration.json`）。环境未配置 OpenAI/Anthropic 官方凭证（无 `OPENAI_API_KEY`/`ANTHROPIC_API_KEY`），因此 R2 的 Responses/Anthropic 实模验证不可执行。
- **需要作者裁决**：
  - **A（推荐）**：以当前可用 `q2_0` 重新冻结 B71 实模预注册（批次预算沿用：≤2 批次、场景 900s、input 120s/turn 360s），随后跑 CP4b-2/G6 实模批次；R2 Responses/Anthropic 实模等官方凭证窗口。
  - **B**：等原单槽 `iq3_s` 窗口，预注册不变。
  - **C**：先做 CP5 无窗口收口与 R2 预览 UI 设计，实模窗口另排期。
- **纪律**：未获批准/窗口前不启动实模批次、不伪造 PASS、不以机制层证据代签模型行为层；预注册不先跑后补。

### 原生批次验收状态（2026-11-06）

- **授权（已确认就绪，不需要作者再处理系统对话框）**：辅助功能 `AXIsProcessTrusted()=true`、CGEvent `CGPreflightPostEventAccess()=true`、屏幕录制 `CGPreflightScreenCaptureAccess()=true`；真实批次里窗口 AX 读取、CGEvent 输入投递（`cgevent_to_pid`）、截图、后端链路均成功。此前"app 一直等待输入"不是授权问题，而是 harness 等待账/外部驱动流程问题。
- **已修复**（提交 `e5e1491c`）：`turn_result.turn_id` 可能是发送 turn 的后续 steer 步（`<turn>:steer:N`）——外部驱动新增 `turnIdMatches` 统一匹配；`tauri_slice_verify.sh` 普通页面批次固定 `NOVEL_TEST_DB_DIR`（避免 reset/seed/后端各自落到不同库）。
- **2026-11-07 A 收口后复验 = 通过（确定性 provider 真实页面）**：`artifacts/slice-verify/b71-first-consumer-tauri-native-b71-a1-03/`（HEAD `26824567`，surface=tauri / driver=ax-native-system-ui / provider=slice_verify）**19/19**：真实窗口显示末页事实与读取活动、两次真实只读探索、turn_result 无待采纳产物、零生产写入、生产源码指纹未变、3 次真实模型调用且观察与 tool call 逐条 call_id 绑定、续读 next_offset 与 query 原字节、真实章节 ref、严格前缀、最新 scope 关闭探索、application_base 不重复观察、调用配对/消费计数一致；cleanup remaining=[]。
- **根因与修复（分批如实保留）**：`b71-a1-01`（A1 下沉后首跑）仍 `wait_wire_timeout:b71:turn_result`，经 wire 帧定位——判断替身 SliceVerify 仍按旧渲染文本「## 探索观察/### 观察 N」识别观察，canonical IR 下第二次判断重复同一 `chapter_read`，产品正确进入 `no_progress_stopped`/`awaiting_author`。修复仅 test-support：判定链携带 `%NovelCommon.RequestIR{}`、`full_read_last_observation` 从结构化 observation block 读取 summary（legacy 文本路径保留兼容），并补 3 条 IR 全章识别回归测试；提交 `26824567`。`b71-a1-01`（失败，只读保留）、`b71-a1-02`（适配后试跑 19/19，工作区非 clean HEAD，不作最终证据）、`b71-a1-03`（clean HEAD 最终证据）。
- **未闭环（不代签）**：真实模型（实模 CP3b/CP4b-2 语义与缓存）、R2 流式生命周命/Responses SSE、G6 压缩后真实请求、CP5 最终收口仍开放；本批为确定性 provider 页面证据。
- **复验方式**：`TAURI_NATIVE_SYSTEM_DRIVER=1 TAURI_NATIVE_TRANSPORT_PROXY=1 TAURI_NATIVE_ARTIFACT_TAG=<新标签> bash scripts/tauri_slice_verify.sh b71-first-consumer` → 等 `<artifact-dir>/native-driver-ready.json` → `node scripts/native_b71_drive.mjs <artifact-dir>`；失败证据在 artifact 目录 `failure.json`/`native-transport.jsonl`/`native-input-events.jsonl`。

### CP5 无窗口收口复核（2026-11-07，R2 后）

- **范围**：在不依赖真实模型/真实页面的部分完成 CP5 要求的「ADR/contract/设计/索引/事实台账/恢复指引对齐 + 逐项证明」；真实模型与页面证据明确列为未闭环，不标 CP5 done。
- **本轮已完成（确定性侧）**：
  1. **全量门禁**：`mix check` EXIT=0——compile -Werror、codegen enums/author_visible、lint_enum_literals、xref 无环、全量各 app 测试 0 failures（agent 502、domain 446、persistence 399、application 1349、web 196、e2e 1 等）、arch_check、adr_trace 30/30、I-CACHE（含三 wire 投影）全部 enforce 通过；module-size 与 `mix format --check-formatted` 通过。
  2. **静态扫描**：`bash scripts/ai_static_scan.sh --top 10` = 19 passed / 2 failed（既有 task-done manifest pending + gitleaks 6 项既有处置），7 findings 全部既有 disposition，**touched files 命中 0**；无新增 P0/P1。
  3. **不变量**：I3 4/4、I1 4/4、I2 3 pairs/0 violations、N-NARR PASS、I-CACHE 全 PASS（chat 18420/29704、anthropic 18482/23517、responses 18532/23649，coverage enforced=true）。
  4. **文档/索引/台账对齐**：B71 状态行、当前执行入口、CP 表与恢复指引（本次）；VS-00L §16.15/§17/§19.3（R2 记录）；ADR-0033 §6/A1 修订（2026-11-07 已对齐）；project-ledger 2026-11-07 多条事实；NEXT 当前任务与阻塞；`apps/novel_agent/README.md` R2 模块与测试索引；`scripts/scenario_invariants/README.md` 三投影说明。
  5. **门禁脚本缺陷修复**：`arch_check.exs`/`adr_trace.exs` 成功分支 `System.halt(0)` 会截断 `mix check` 后续命令（adr_trace/I-CACHE 此前实际未在 mix check 执行），已修复（`833cf490`）。
- **未闭环（不代签）**：真实模型窗口（`q2_0` 重新预注册尚未冻结）、CP4b-2 实模行为/缓存/usage、G6 实际压缩后请求、真实页面流式正文预览与实时启动/确认失败分支页面证据、I10 文学质量。CP5 保持 doing，不标 done。
- **2026-11-07 追加（R2 预览页面证据）**：确定性真实页面证据新增 `artifacts/slice-verify/b71-authoring-transcript-tauri-native-stream-preview-06`（provider=`streaming_slice_verify` 仅页面批次脚本显式注入；真实 Tauri 窗口生成中 AX 采样「正文生成中」+ 真实正文片段、`submit_tentative_artifact`/`item_id` 零泄漏；writer run 30 条 author_content_delta chunk；verifier 7/7；最终 turn_result 完成）。CP5 确定性证据清单据此更新；真实模型流式行为、Responses/Anthropic 实模与 I10 仍为未闭环，不代签。
- **复验**：确定性部分用 `mix check` + 静态扫描 + 五个不变量 driver 复跑即可复现；实模按本文档「B71 收口剩余执行条件」在获准窗口后执行。

### q2_0 实模批次（2026-11-07，作者裁决 A 执行记录）

- **预注册**：`artifacts/model-contracts/b71-cp1/scenario-preregistration-q2-0-20261107.json`（执行前冻结；场景/判据/预算沿用 20261031 版本；模型改为 Strata 当前可用 `q2_0`，作者 2026-11-07 选择 A 授权重冻结）。
- **批次结果（全部只读保留，不重跑换分）**：
  1. `q2-0-01` **PASS（required mechanism）**：`artifacts/slice-verify/b71-first-consumer-live-q2-0-01/`。真实 provider=strata 3 次调用（`stream:true`、tools=7、request_message_counts 4/7/9），required_mechanism **7/7**（ir_projection_structure / no_giant_user_document / no_user_pseudo_correction / append_only_prefix / author_bytes_exact / unadopted_zero_write / usage_collected），canon 零写，`run_status=awaiting_author`/ask_author。**未触发**：tool_call_count=0 → G2/G3/G4/G5/G6；Why 按钮 `why_button_scrolled_but_not_visible`（驱动观测缺陷）。证据缺陷：summary/checks 的 model 字段因 harness 默认值显示 `iq3_s`，实际服务端模型为 `q2_0`（请求 body 无 model 字段、`/v1/models` 仅 q2_0）；已在后续修复 harness 并记录。
  2. `q2-0-02` **FAIL（harness 证据时序竞争）**：driver 正常完成，runner 在 `strata-slot.json` 落盘前开始 verify（live driver 先写 ui-complete、finally 才写 slot）。实际证据完整（`strata-slot.json` model=q2_0、loaded_before/after=false、unloaded=true）。修复：`writeUiComplete` 移到 finally 证据全部落盘之后（与 auto-maintenance driver 既有顺序一致）。
  3. `q2-0-03` **FAIL（真实模型行为失败，非 harness）**：run terminal failed（wire），2 次 provider 调用；runner 断言 `usage_collected` 失败。如实登记，不重跑换分。
- **harness 修复（2026-11-07）**：`strata_lifecycle.mjs`/`authoring_live_evidence.mjs` 的预注册模型名改为可经 `B71_STRATA_MODEL` 指定（默认保持历史 `iq3_s`）；`native_b71_live_drive.mjs` 的 driverLog.model 读取 `B71_STRATA_MODEL` 并修复 ui-complete 时序竞争；`native_b71_batch.sh` 注释同步。harness 单测通过（22 pass）。
- **判定**：q2_0 下 CP3b 机制必选项可复现 PASS，但**完整实模场景（工具调用/观察回流/G2–G6/压缩后请求）未触发**；CP4b-2/G6 结论不成立。R2 Responses/Anthropic 实模仍需官方凭证。**不代签** CP4b-2/G6/CP5/I10。
- **后续入口**：① 更强模型窗口或官方凭证后按同一预注册重跑（先冻结后执行、失败只读保留）；② G6 需 auto-maintenance 场景（`B71_AUTO_MAINTENANCE=1`，需同 run 多回合且压缩实际触发）；③ 真实页面流式正文预览证据随流式 provider 批次取证。

### Splash 实模窗口授权与冻结（2026-11-13）

- **作者授权**：2026-11-13 全局授权全程使用 Splash（本机 OpenAI 兼容入口，当前模型 `local/Q4-PLE4`，262k 上下文）；不再依赖 Strata `q2_0`/`iq3_s` 窗口；R2 Responses/Anthropic 实模仍缺官方凭证。
- **冒烟证据（2026-11-12T16:28Z，非正式批次，不替代场景验收）**：
  - 非流式：`finish_reason=tool_calls`，`arguments` 为完整 JSON；
  - 流式：`finish_reason=tool_calls`，12 个 `tool_calls` delta，`include_usage` 返回 usage；
  - 多轮：第 2 轮带 `tool` 结果后 `finish_reason=stop`，content 引用观察，无重复 tool_call；
  - usage：prompt/completion/total + `cached_tokens` + `reasoning_tokens`。
- **预注册**：`artifacts/model-contracts/b71-cp1/scenario-preregistration-splash-20261113.json`（`preregistered-frozen-before-run`；场景/判据/预算沿用 q2_0 20261107，模型/provider 改为 Splash；supersedes `b71-cp4b2-live-q2-0-20261107`）。
- **下一步**：按本预注册执行 CP4b-2/G6 实模批次（真实 Tauri 页面 + Splash）；失败只读保留、不重跑换分；G6 的 auto-maintenance 场景仍按需单独构造。
- **不代签**：CP4b-2/G6 未跑前不标 PASS；I10 文学质量不代签；R2 Responses/Anthropic 实模仍需官方凭证。

### 2026-11-08 审核轮：clean 度收口、门禁真实性与实模回归（进行中）

- **触发**：作者要求以 B71 完成度为标准，结合项目愿景与元原则，从整体性/系统性/架构合理完整性审核实现；项目未发布、不需要兼容历史、保持 clean 度、彻底重构；允许按可 review 粒度逐批提交；本地模型可运行。
- **三项只读审计**（报告在 `artifacts/b71-audit-20261108/`，基线 HEAD `2c989d2c`，工作区干净）：
  - `contract-report.md`：P0=0 / P1=3 / P2=8；核心是 standalone 运行受限被误写为传输有限模式持久事实、Chat 流式未声明 `stream_options.include_usage` 导致 OpenAI 官方 route usage 静默为 0、契约真源（ADR-0033/adr README/08 §26）仍写「未提交工作区/待独立验证」。
  - `arch-report.md`：P0=0 / P1=4 / P2=11；核心是 `SSEStream.Result` 逐字重复 `materialize/1`（95 行死代码）与由此暴露的门禁假绿、error3 增量与 flow state 两种形状的兼容读取、私有历史 checkpoint v2/legacy 只读链、前端生产 stub 语义与测试替身作者名、若干无消费者 API 与文档漂移。
  - `test-report.md`：P0=0 / P1=4 / P2=9；核心是 R2 预览 verifier 判据名不副实（只验文件存在、checks 硬编码）、system 规则/版本落地零测试、B80 迁移的「重编号采纳后账面重算」唯一触发路径 0 测试且 rescue 吞异常、显示名断言锁死已退役测试替身。
- **P0（本轮实测确认，证据链更正）**：干净编译下 `mix compile --warnings-as-errors` 因上述重复 clause **EXIT=1**；而常规增量编译用 manifest 跳过该文件，门禁假绿。2026-11-07 CP5 记录「mix check EXIT=0」不能作为当前零警告证据。处置：
  1. 删除重复定义（`result.ex` 334→287 行）；
  2. `mix.exs` 的 `mix check` 首步改为 `compile --warnings-as-errors --force`，零警告门禁必须覆盖全部文件；
  3. 本记录如实更正：R2 提交（`119b7c35`）后的干净编译结论未在 2026-11-07 被验证，CP5 复核需以本轮门禁结果为准。
- **契约修复**：`standalone_operation` 不再进入 `IR.projection.finite_mode`/`ProviderRun.metadata.finite_mode`（运行恢复受限与传输能力受限分离）；Chat 流式请求声明 `stream_options.include_usage`；Provider behaviour 收敛为唯一 `execute/5` 执行入口（删除 `complete/4` callback 与不可达兜底）；删除无生产消费者的 Gateway 诊断 API、`AdapterExecution.non_stream_timeout/2`、`TimeoutPolicy.local?/profile`、`CapabilityProfile.complete?/1`、测试专属 `AuthoringTranscript.append_checkpoint/6`。
- **架构干净化**：error3 第三元素与 flow state 的关系按 runtime 契约收敛（flow state canonical = `stage_state.judgment_transcript`；error3 第三元素 = stage_state 增量、顶层 `judgment_transcript` 唯一位置），删除跨形状兼容读取与不一致拒绝兜底；私有历史 checkpoint **v2/unversioned/legacy 只读链退役**（未发布原则；历史证据目录只读保留，不删作者数据；未知版本诚实拒绝）；前端生产代码与作者可见名不再认知 `stub`/`slice_verify` 测试替身（统一 fallback「当前模型服务」，测试环境替身通过 `list_models` 模拟真实 provider）；`AuthorProseStream` 正确解码 `\uXXXX`（含分片与代理对，不再泄漏 hex）；`ResponsesDecoder` 参数累积键与 item 身份同源；B80 残留 CSS 死代码清理。
- **测试资产修复**：R2 预览 verifier 改为读取真实 turn_result/流式增量判据并补负例；新增 system envelope 规则/版本顺序与负例测试；补重编号采纳账面重算回归并让 rescue 可观测；`su01-model-provider-switching` 场景文案随作者可见名 fallback 更新；相关退役分支测试删除/改写为「未知格式拒绝」负例。
- **测试验证体系统一前置（作者要求）**：新增 `scripts/lib/test_env.sh`（`novel_test_db_dir`/`novel_test_db_prepare`：目录解析、可选 reset、create+migrate、migrate 失败 fail-closed；`novel_wait_for_http`；`novel_ports_precheck`），`scripts/ai_static_scan.sh`、`scripts/slice_verify.sh`、`scripts/tauri_slice_verify.sh`、`scripts/dogfood_run.sh` 与 CI 全部复用同一前置；`scripts/lib/test_env.test.mjs` 覆盖行为与接线负例。删除各入口自带的建库三连与 db 目录语义漂移。
- **验证**（提交后 clean HEAD 复跑，均通过）：`mix check` = EXIT 0（强制全量编译零警告 + 全 app 全量测试 0 failures + xref 无环 + arch + adr_trace 30/30 + I-CACHE 10 行 enforce）；五个不变量 driver 全 PASS；`bash scripts/ai_static_scan.sh --top 10` = **20 passed / 1 failed**，唯一 fail 为既有 gitleaks 6 项处置（touched=0，无新增）；前端 typecheck/lint/test 全绿（53 files / 484 tests）、`frontend_audit.sh` 27 pass / 0 warn / 0 fail（含 Tauri app+dmg 构建）、`check_design_trace.sh` 25 通过；`node --test scripts/lib/test_env.test.mjs` 10/10；确定性页面批次 `b71-first-consumer-tauri-native-audit-1108`（HEAD `eca29943`）= 19/19 PASS。
- **实模批次（2026-11-08 08:43–08:47Z，PASS）**：预注册 `artifacts/model-contracts/b71-cp1/scenario-preregistration-iq3-s-20261108.json`（执行前冻结；Strata `/v1/models` 恢复提供 iq3_s）。批次 `b71-first-consumer-live-cp4b2-iq3s-01`（surface=tauri-native、driver=ax-native-system-ui、provider=strata、model=iq3_s）：
  - **required_mechanism 8/8 全 true**：ir_projection_structure、no_giant_user_document、no_user_pseudo_correction、append_only_prefix、used_context_refs_within_boundary、author_bytes_exact、unadopted_zero_write、**usage_collected**。
  - **真实多轮**：7 次真实调用（planner×5、writer、evaluator，全部 completed、llm-calls status=200），`request_message_counts` 严格追加 4/7/10/13/16/19/22；`replay_only_tool_calls=21`（同一 tool_call 在后续请求按历史回放 6/5/4/3/2/1 次），真实工具名 `judgment_decision`；产出 1 个 tentative 候选（had_candidate=true、run_status=completed、作者可见回复 present）、canon 零写、refs violations=[]。
  - **usage/缓存/流式（F-2 修复验证）**：每次调用均有非零 input/output tokens（例 input 9061→13048→16767、output 157→192→479），`cached_tokens` 0→9218→13240（provider 前缀缓存命中），`ttft_ms` 14768/15434/15632、latency 16–22s（真实流式）；llm-calls response.usage 与 provider_outputs.usage 同源。
  - **单槽核验**：loaded_before/after=false、unloaded=true；3 张真实页面截图 + AX 文本 + wait-ledger。
  - **未触发（如实登记，不代签）**：G2/G3/G5/G6（`tool_call_result_binding`/`observation_reaches_next_request` 判据为 null，verifier 不把 replay-only 历史回放当作本轮新观察）；I10 文学质量不代签；Responses/Anthropic 实模仍待官方凭证。
  - **G1–G6 离线切片（复用 `scripts/b71_golden_slices_from_live_batch.mjs`，不重跑批次）**：本批 7 条真实请求字节分析——**G1 ✅**（system=1、application_base 在 author 前、author index=3、author 字节 sha256、7 个工具）、**G2 ✅（仅投影/历史回放层：6 个唯一 tool_call IDs 与 6 个 tool_result IDs 全量 call_id 绑定、pairing_errors=[]、replay 出现 21 次、6 个后续请求均携带 tool_results；本轮行为层未触发新观察，verifier 不把 replay-only 当本轮观察——正式 G2 由 B82 页面+逐调用证据签署）**、**G4 ✅**（候选工具 `submit_tentative_artifact`；全部工具调用名 judgment_decision/agent_plan_draft/chapter_mission/submit_tentative_artifact）；**G3/G5/G6 未触发**（无 failed validation / 无处置事实 / 无压缩标记），如实不代签。报告 `.../golden-slices/live-golden-slices.md`。
  - **`stream_options.include_usage` vendor 接受度矩阵（作者 2026-11-08 同意候选，本轮取得首批证据）**：`strata/iq3_s` 由本批真实产品请求取证（usage/cached_tokens/ttft 全部回收）；`lmstudio/qwen3.8-flash-next@iq4_nl` 由外部直连探针取证（接受该字段并返回 usage chunk：prompt 56 / completion 8 / reasoning 8，`[DONE]` 正常终止；q4_0 首测为 LM Studio 引擎 SIGSEGV 环境问题，非字段拒绝）；DeepSeek/OpenAI/Anthropic 无凭证未取证（官方文档依据，待凭证窗口）。结论：现有「对全部 OpenAI-compatible Chat wire 统一发送」在两个本地 vendor 上成立，暂不需要 vendor 级开关；证据见 `artifacts/model-contracts/b71-cp1/vendor-stream-options-matrix-20261108.json`。
  - **G6 实模批次（2026-11-08 09:45Z）**：按作者 2026-11-08 同意的新预算冻结预注册 `scenario-preregistration-g6-iq3s-20261108.json` 后启动，**预检即失败：Strata App 不可达（0 次调用、未进入产品链）**——属外部环境变化（此前 iq3_s 可用），非产品/判据失败；不重跑换分，预注册保留待窗口恢复后按原判据执行。G6 仍未取证，不代签。
  - **G6 实模批次 02（2026-11-08 10:10Z，Strata 恢复后）**：按同一冻结预注册执行，**FAIL（1 次真实调用、0 压缩）**——模型在首次判断后进入 ask_author（询问要看哪一章，界面「等待你回复 · 创作」），driver 第二次发送前 `wait_ax_timeout:input_ready`（底部输入区被「等待即回答」接管为回答模式，driver 的 rawWaitInputReady 未识别），runner 记 external_driver_failed。**归因=场景/harness 输入模式（跨 run 续行无法进入同 run 多回合，维护范围仅同 run），非产品缺陷**；压缩未触发，按预算纪律不重跑换分。G6 仍未取证，不代签。证据 `artifacts/slice-verify/b71-first-consumer-auto-maint-cp4b2-g6-iq3s-02/`。
  - **G6 场景观测 smoke（2026-11-08 10:30Z，A3b multi-turn，非验收）**：为定位批次 02 的同 run 多回合可行性，跑 `B71_AUTO_MAINT_SMOKE=1`（driver 走 `runMultiTurnFlow`，不产验收证据）。**同 run 多回合真实成立**：模型 ask_author → driver 自由文本 steer → `run_resumed`/running；usage 8996→12929 已越小窗口（4096×0.70）。但同 run 内更早回合 **complete_exchanges=0**（<K=4）、`checkpoint_events=0` → 自动维护**正确未触发**。**G6 仍不可构造**：受真实模型单轮内交换不足限制（与 A3b 既有结论一致），非产品缺陷；不调 K/窗口凑触发、不把 smoke 当验收证据。证据 `artifacts/b71-native/a3b-smoke-cp4b2-g6-smoke-iq3s-01/`。

### G6 multi-turn 正式场景改造与两批真实执行（2026-11-08，作者授权②）

**harness 改造（非产品代码）**：按作者「改造 harness 支持同 run 多轮连续 steer 的正式场景」授权，落地：
- driver `runMultiTurnFlow`：1 次 steer 观测 → **同 run 连续 steer 循环**（直到自动维护触发 / `B71_AUTO_MAINT_MAX_STEERS=6` 上限 / run 终局），每轮记录 pause/steer/resume 与 canonical blocks 口径交换事实（修正旧口径读 `message.tool_calls` 恒空的读数 bug）；触发后补 `after-maintenance/after-expanded/after-next-request` 作者可见证据与「压缩后真实请求」。
- verifier：新增 `C11_multi_turn_same_run`（同 run pause/steer/resume 真实成立）；`C7`（刷新幂等）/`C8`（失败静默）明确**不属于 G6-multi-turn 场景范围**（ok=null 不进 required、`not_signed` 明示），不放宽也不伪装通过；common/wire 断言对该场景适配（同 run steer 不产生额外 user_message 帧，wire 只要求首轮输入与最终 turn_result ≥1，同 run 多回合由 C11 判定）。新增 3 个正反例测试（node --test 9/9）。
- batch：新增正式入口 `B71_AUTO_MAINT_MULTI_TURN=1`（与 smoke 互斥、正常 runner verify）；runner 修复 **auto-maintenance journey 的 verify 前 cleanup**（此前 verify 在 EXIT cleanup 前执行，C10 必然 fail——b1 暴露，b2 验证修复通过）。

**冻结预注册并执行 2 批（如实不代签）**：
| 批次 | 输入设计 | 结果 | 关键事实 |
|---|---|---|---|
| `cp4b2-g6-mt-01` | b1 默认（两章对比） | FAIL（压缩未触发） | C1/C11 pass；steer 1 轮后 run completed；canonical 交换 **4**（< 触发所需 >4）；usage 32497 越线 11×；C10 因 verify 时序 fail（已修，原判定保留） |
| `cp4b2-g6-mt-02` | 更强逐章核对 | FAIL（多回合未成立） | 首轮直接 run completed（未 ask_author）→ 无 steer 机会；交换 2；usage 16864；C10 pass（修复验证） |

**结论**：自动化 harness 已可正式构造「同 run 连续 steer」，两批真实执行均未触发压缩——b1 差 1 个完整交换、b2 模型直接终局。**G6 受 iq3_s 当前单 run 交换能力/暂停时机限制，保持 known-gap**；不调 K/窗口/判据、不重跑换分、未触发不代签。下一步需更强模型窗口或产品侧的独立压缩触发场景设计（非 B71 协议问题）。

### 观察驱动多轮修正与 obs-01（2026-11-08，作者审核「多轮是观察还是写死」后）

**问题定位**：上两批的 C1/C2/C11 事实来自观察，但「每轮 steer 文本」写死（固定模板），违背「像用户一样操作」红线，且使 b1/b2 结论只能算 harness 初步可用——固定文本可能正是模型行为不可控的原因之一。

**改造（非产品代码）**：driver 每轮先从真实回答面板读取问题文本/选项（`readAnswerObservation`），按预注册冻结策略作答（`planObservedAnswer`：有选项→按关键词选题；自由问题→提取对象词生成对应回答；无对象词→fallback 模板），记录 `question_text → answer_source/answer_text` 绑定；verifier C11 新增观察驱动判据（每轮问题绑定 + ≥1 轮来源为 option/extracted_text；fallback 刷轮不算），新增 2 个负例测试（node --test **11/11**）。

**批次 `cp4b2-g6-obs-01`（观察驱动，单批冻结预注册）**：FAIL（模型未暂停）——同一默认输入在 b1 中曾 ask_author，本批**首轮直接 run completed**，0 轮 steer/0 观察问题，C11 按新判据正确 fail（`multi_turn_not_observation_driven`）；压缩未触发，C1/C10 pass。**真实模型同一预注册输入跨执行行为不一致（采样非确定性）**。

**G6 收口判定**：三次真实执行（b1 差 1 交换、b2 直接终局、obs-01 直接终局）均未触发；观察驱动 harness 已就绪且判据能正确拒绝「固定文本/fallback 刷轮」。G6 保持 **known-gap**（iq3_s 暂停时机与单 run 交换能力不稳定），不重跑换分、不调判据、不代签；下一步需更强模型窗口或产品侧独立压缩触发场景设计。

### 确定性压缩场景（方案 A）实施进展与阻塞（2026-11-08）

**已执行探针（确定性页面真实批次 + 产品化运维配置）**：
- `probe-01`（`b71-authoring-planning` + `NOVEL_AUTO_MAINTENANCE_ENABLED=1` + `NOVEL_CONTEXT_WINDOW_OVERRIDES=slice_verify:1000`）：批次 PASS；单 run **5 个完整交换**、usage 861/936（> 2867 阈值口径的等价小窗口）、**checkpoints=0**。
- `probe-03`（`b71-authoring-revision` 同配置）：批次 PASS；单 run **5 个完整交换**、**checkpoints=0**。
- `probe-02`（`b71-authoring-transcript`）：驱动失败 `activation_unconfirmed`（本地窗口激活环境问题，未进入产品链，不登记为产品结论）。

**根因（代码级）**：`TranscriptCompaction.plan_maintenance/2` 以「最后一条 `role=="user"` 消息位置」为当前回合起点，**只整理更早作者回合**的完整交换；确定性 journey 每个 run 都只有 1 条 user 消息（历史确定性批次同样如此），5 个交换全部属于当前回合 → `{:ok, :nothing_to_compact}` → 自动维护**正确地**不触发。不是压力/fixture 数量问题。

**尝试过的构造（已实验、代码已回退，不留在仓库）**：`SliceVerify` 增加 env 门控分支，在判断阶段循环返回 `judgment_decision explore`（每步 1 个只读交换），累计 5 个交换后返回 `ask_author` 暂停，驱动观察作答（含确定性标记）→ 同 run 恢复，期望安全点自动维护触发。**实验结果失败**：产品判断协议在首轮探索观察产生后不再开放 explore（`exploration_not_available`/`invalid_tool_arguments`），自造 explore 参数被 `judgment_protocol_violation: :invalid_tool_arguments` 拒绝 → `run_failed`。说明「判断阶段循环 explore」不是可用构造路径；所有 WIP 代码已回退，工作区 clean。

**「plan 多步执行中途暂停」核查结果（2026-11-08，选项 a 已执行）**：改回 fixture 判断阶段返回 `ask_author` 后重跑确定性批次（`slice=b71-authoring-planning` + planning 输入 + marker + 确定性 auto-maintenance 驱动）：DB 显示单 run **5 个完整交换**（judgment_decision → plan_draft → plan_revision → submit×2）、**judgment_decided 仅 1 次**、单 user 消息、**checkpoints=0**。即：**产品流程只在 run 开头调用一次判断阶段（judgment），其后由计划起草/修订与机械执行推进，执行中途不存在判断步骤**——无法在"5 个交换之后"通过判断阶段插入 `ask_author`；而 confirmation 交接的确认动作不写 user 消息（不构成更早回合）。**结论：确定性多回合在现有产品语义下不可构造**（除非产品新增"执行中途向作者提问"能力）。所有 WIP 已回退、工作区 clean。

**结论与下一步设计选项（需作者裁决方向）**：**结论与下一步设计选项（需作者裁决方向）**：
1. ~~**plan 多步执行中途暂停**~~（**已核查否决**，见上）：产品判断阶段仅在 run 开头调用一次，执行中途无判断步骤；无法插入执行后 `ask_author`。
2. **产品侧语义确认**：若产品在「执行中途向作者提问」只有 confirmation 交接（其确认不写 user 消息 → 无法构成更早回合），则确定性多回合在现有产品语义下**不可构造**，需回到方案 B（业务事件触发点）或方案 C（作者可见入口，需修订 §16.16/§18 + UI 授权）。
3. **回实模**：保持 G6 known-gap，等更强模型窗口后按观察驱动 multi-turn 场景重跑（harness 已就绪）。

**证据保留**：探针与实验批次目录在 `artifacts/slice-verify/*cp4b2-g6-det-*/`、`artifacts/b71-native/a3b-smoke-cp4b2-g6-det-smoke-*/`（gitignored，只读保留）；`probe-01/03` 的 5 交换/压力/0 checkpoint 事实是本节的依据。**未代签 G6、未改判据、未留下未验证代码。**
- **状态**：CP5 保持 doing；真实模型行为、页面层实时事件/确认失败分支、I10 文学质量仍不代签。


### 后续候选与执行条件（作者 2026-11-08 同意登记）

以下三项不在本轮执行范围内，需独立预注册或独立任务文档；未获授权/窗口前不启动、不代签：

| 候选 | 目标与判据 | 执行前置 | 当前可复用的确定性基础 |
|---|---|---|---|
| **G2–G6 切片补证** | 在真实 run 上逐类取证：G2 观察进入下一请求、G3 校验失败原生回流、G5 作者边界后新授权、G6 显式压缩后请求（covers/refs/versions/omissions/字节可回查） | 新冻结预注册（单场景、预算、判据先冻结后执行）+ 真实模型窗口；G6 需 auto-maintenance 同 run 多回合场景（A3b 已知受模型行为限制，不调 K/窗口凑触发） | 本轮 `b71-first-consumer-live-cp4b2-iq3s-01` 已证明真实多轮/工具历史回放/tentative/usage；`request_message_counts` 4/7/10/13/16/19/22 与 replay_only_tool_calls=21 可作追加式前缀基线（**2026-11-08 承接：G6→B81 CP5；G2/G3/G5→B82**） |
| **`stream_options.include_usage` vendor 矩阵** | 逐一取证 OpenAI-compatible Chat wire 各 vendor（LM Studio/Strata/DeepSeek 等）对 `stream_options` 的接受度与 usage 回收；不接受的 vendor 改为 vendor 级开关，结论回写 VS-00L §6 与 adapter 能力事实 | 真实窗口逐 vendor 批次；不伪造兼容结论（当前统一发送依据是 OpenAI/DeepSeek 官方文档，仅机制层） | 本轮 iq3_s 批次已取得真实 `input/output tokens + cached_tokens + ttft`；单测已覆盖「请求含 include_usage」与「缺 usage 帧保持 0 不伪造」（**2026-11-08 承接：B83**） |
| **架构/测试债务** | ① `novel_common` 的 `LogEmit`/`LLMLog` 文件 I/O 与 `Task.start` 迁出纯契约层，并给 `arch_check` 增加 common I/O 禁止规则（当前 AGENTS 声明但门禁未覆盖）；② `novel_web` 193 tests/532s 慢测试定位与收敛 | 独立任务文档（登记于 `docs/design/00f-capability-atlas.md` P2-E）；涉及日志证据链与全仓测试基础设施，按一次一个单元拆分 | B71 审核轮 arch P2-10 已给出行号与门禁缺口证据；web 慢测试已在 audit 记录中量化（**2026-11-08 承接：common 日志 I/O 已由 ADR-0034 闭环；剩余 web 慢测试→B84**） |

### 2026-11-08 任务承接变更（登记全，B71 不再自承 G6）

ADR-0035（会话级 canonical 创作上下文）获作者批准后，B71 剩余候选的承接关系变更如下，避免重复承接与"构造场景"：

| B71 原候选 | 承接任务 | 说明 |
|---|---|---|
| G6 压缩后真实请求 | **B81 CP5** | ADR-0035 落地后由真实多轮会话自然触发压缩并取证；B71 不再构造单 run 多回合/异常路径场景；历史探针与失败批次证据只读保留 |
| G2/G3/G5 黄金切片补证、Responses/Anthropic 实模 | **B82** | 每片独立冻结预注册、独立批次、如实登记；G6 不在 B82 |
| vendor `stream_options.include_usage` 矩阵 | **B83** | Strata/LM Studio 首批结论已登记；OpenAI/Anthropic 凭证缺失 → blocked |
| 架构/测试债务 | **B84** + ADR-0034 已闭环 | `novel_common` 日志 I/O 已由 ADR-0034（`novel_telemetry`）迁出；剩余 `novel_web` 慢测试与 00f P2-E 由 B84 承接 |
| B71 CP5 最终收口 | 依赖 **B81 CP5**（G6）+ **B82**（G2/G3/G5/实模） | CP5 保持 doing；B71 的契约/历史证据/I10 不代签边界不变 |

- B71 状态保持 doing；G6 明确移交 B81 CP5，B71 原任务保留历史证据与契约，不再作为 G6 的排期/执行入口。
- **2026-11-09 状态更新**：B81 CP1（会话级 canonical 事实源）已完成并通过全量门禁 + native 真实页面 19/19；G6 的取证对象随之变为**会话历史**（跨 turn 累计已完成交换），CP5 验收设计与 6 项判据见 B81 §8.6；CP2–CP4 未实现前 G6 仍不代签。B71 CP5 收口仍依赖 B81 CP5 + B82 证据。
- 相关任务状态源：B81 §7.3（上下游/前置/后置关系登记）与各承接任务文档。

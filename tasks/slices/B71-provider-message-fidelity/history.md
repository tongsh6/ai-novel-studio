# B71 · 历史、原子提交与确认

[总任务](../B71-provider-message-fidelity.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

### CP4b 私有历史持久化开工检查（2026-11-02）

- **Contract**：VS-00L §16.8、现有 authoring-transcript/v1 与 Interaction 运行归属；新增私有 `agent_runs.authoring_transcript`，durable v3 引用它，v2 仅只读兼容。本次不扩大公开 AgentRun/TurnResult schema。
- **Invariant**：同一 run 只有一个 canonical 存储源；不可变身份严格匹配；旧消息完整前缀保留；显式压缩先持久后确认；源结果与修订 child 不混淆；历史回查不授予续跑权限。
- **Boundary**：novel_application 负责 transcript 语义、身份绑定与状态转换；novel_persistence 负责私有存储和事务。复用已有 runtime/replay/问题事务，agent/domain 不新增 I/O，web/frontend 不接触 raw checkpoint。不改 B77 与无关 WIP。
- **Consumer**：真实 bounded 修订 run、既有 durable checkpoint、AuthoringReplay/Why、AgentRunService 离线恢复；不是新建脚手架或测试专用存储。
- **Proof**：红绿测试覆盖 bounded 终局/失败历史、v3 引用及 legacy v2、JSON 往返三投影、错会话/错父轮次/损坏、旧消息截断拒绝、缺 task/SQL 拒写全回滚、source+child 同 parent 与 turn_rev 身份；后续结果提交故障注入验证无虚假成功广播和真实消耗保留。编译基线已通过；全量和场景门在实现后复跑。
- **Acceptance Driver**：补既有 B71 native AX 修订场景，真实生成正文/发现后点击修订，联合 Interaction/run/请求/回执身份核验；再打开 Why，确认不调用 Provider。产品验收感知为 no；该场景、普通结果原子提交和确认入口仍为计划内未闭环项。
- **Exploration**：本步不物化新作品要素；只留存已有 Base/观察/used_refs，沿现有共享 IR 校验恢复，不补专用知识 packet、不推断未发生的模型认知。
- **恢复核验**：桥 active/running/queued 均为 0，最近任务 completed；未重派原任务。保留此前 2694/661 的局部基线及 pending UI 门禁，新增实现不得沿用旧结果代签。

### CP4b 私有历史首轮审查（进行中，未接受）

- worker 已新增私有列、snapshot 事务、v3 引用及恢复 helper，并报告 persistence 365、application 目标集 164、web 17 项通过；application 全量 1195 中 9 项新的回查红测试失败。只迁移测试 DB，未改真实用户库。
- leader 独立 `leader-private-history-boundary-probe.exs` 取得 **6 tests / 6 failures**：bounded 读取错误依赖 durable 版本；坏私有历史回退 v2；不带 transcript 的状态更新可改 session；同时改 row/checkpoint 也可重绑；未知格式可写；空 JSON 抛异常。该结果否定首轮边界完成声明，已交 worker 修复共享选择/写入边界，不能以目标集绿色代签。
- 首批回查测试也经审查返修：身份冲突必须 partial/无错误活动，不指定任一方胜出；旧副本排除断言必须实际写入不同旧内容。现有 11 项测试通过静态语法/格式检查，运行验证仍待 Mix 独占窗口。
- native 证据读取器须同步移除 `parent OR scope + latest`，改为真实 work/session/run/parent 与 task 引用精确关联、严格读取 v3 私有历史；旧批次证据保持原样。此实现与普通结果事务、身份消费者及真实修订 UI 均未闭环。
- **存储返修复验**：leader 已复跑原 6 反例全部通过。另两组独立探针发现：`leader-private-history-json-probe.exs` 的 fresh 三投影成功，但存储 helper 自带的 JSON 转换把日期/时间 struct 展开，恢复三投影均抛 `Protocol.UndefinedError`；`leader-private-history-task-binding-probe.exs` 为 2/2 失败，同作品/父轮次可接管另一 run 的 task，新 checkpoint header 也可写错 run_id。已退回删除重复 codec、补既有/新 header 身份校验。不得把此版标已接受。
- **回查真实红灯**：leader 实际运行 `agent_run_history_binding_test.exs` 为 11 tests / 9 failures（`leader-history-binding-red.log`）；错误覆盖 source/child、错作用域、冲突、旧数据歧义、私有列和重载摘要，非编译失败。待统一定位消费者实现。
- **native 证据读取器已局部接受**：首轮 69 项绿色后，leader 独立 3 反例仍失败：正常换会话重连被拒，join 前及其它 request 的回复被接受。返修改为当前输入的 join_ref + request ref + 合法时间窗，精确读私有列/v3 引用，不回退旧副本。leader 复跑 73 正式 + 3 独立测试全通过；真实 LCOV 的目标函数 CRAP 最高 8.0，74 个 mutation 全部 killed，首轮“协议等价”猜测已撤销。证据 `leader-native-history-scope-green.log` 与 `worker-native-history-scope-review-quality.md`；Dryer 仍不支持 mjs。这只证明验收读取器，不代签新原生页面或完整 B71。
- **存储局部通过**：leader 再次运行 `leader-private-history-final-{boundary,json,task}.log`，原 6 边界、JSON 三投影逐字一致、2 个 task 归属反例全部通过；worker persistence 全量 376、runtime/service/question/codec 112 项通过。task 回滚探针原来比较 create 返回的内存 map 与 DB map，leader 已修正为先回读 DB 基线，并撤销为旧断言增加的 `LongRunTaskLog` 通用 normalizer；保留原探针/红日志，未以修改断言隐藏两处实际归属漏洞。
- **历史消费者首轮未接受**：统一 `AgentRunHistory` 已接 Why/Provider activity/会话重载，11 项历史绑定转绿，leader 复跑 65 项目标通过；新读边界 probe 发现缺版本时 consumer 补造 v2、v3 task 缺 parent 被接受。禁止补造版本，正在返修。原第三项把 workspace 与 work 强制相等的探针基线经真实 `WorkspaceChannel.join/3` 核验有误：topic 命名空间独立于作品；已保留原文件/红日志，改为验证合法 `workspace:lobby` 与缺失 workspace 的正反例，并在 §16.8 说明历史列的 work_id 语义。回查还须统一 batch row scope、畸形显式绑定和公共步骤解析；尚未最终接受。

### CP4b 历史回查与普通结果提交（2026-11-02）

- **回查局部接受**：consumer 已删除补造版本，v2/v3 的 task header/work/parent 均验证，scoped 批量读取与畸形显式绑定拒绝在同一 `AgentRunHistory`，步骤解析复用 `TurnBinding.parse/1`。leader 复验修正后的 4 个读边界探针及 92 项 application/persistence/HTTP 目标全部通过（`leader-history-read-boundary-green.log`、`leader-history-consumers-final.log`）。Why 仅输出安全摘要，Provider activity 不混 source/child，重载用 DB 白名单摘要；这不替代原生修订场景。
- **原子交付测试准备**：首个准备 job `95b4407c-1005-4cf5-a465-d68dbe5f2e9d` 于 1200 秒超时，保留已写的 8 个候选测试；未整包重派。后续只补事务外发布断言/格式，再修正实际运行发现的问题 fixture 缺 `dialogue_goal` 与两个 unused warnings，将两种 SQL 拒写拆为独立用例。
- **有效红灯**：`worker-atomic-valid-red.log` 为 **9 tests / 9 failures**，无构造器/编译错误；覆盖普通/候选/durable 发布时事实未同提交、两种 SQL 拒写仍广播成功、结果存储失败丢计数、失败终局先广播、问题提交失败丢历史/计数、取消晚到丢历史。原始 8/8 红日志中的一个 fixture 错误不冒充产品缺陷。
- **实施设计**：执行完成后先归集真实 history/counts；应用编排使用 persistence 提供的事务边界，把实际持久结果（含作者原文去重裁决）作为状态推进输入，再以同一 snapshot builder 保存 Interaction/trace/run/step/events/private/task；最后发布。问题事务继续复用既有问题/回执规则。失败保留收到的事实，禁止重新执行 Provider、广播未提交成功或用 best-effort 掩盖失败；流式进度不冒充提交。实现转绿后将 snapshot 投影/写入职责收拢到单一应用模块，不保留逐分支补丁或第二份 canonical 缓存。
- **剩余完整闭环**：普通提交实现、工具确认的新作者动作运行/幂等链、真实修订 AX 场景、实际模型能力/工具流式/显式压缩产品入口、实模与 CP5 均未完成；B71 继续 doing。
- **逐调用证据补查**：只读 planning-03/mission-01 的 `worker-revision-native-call-join-audit.md/.json` 显示，14 行 `slice_verify` JSONL 只有请求、没有 response；12 个 canonical calls 中 10 个只在后续请求回显，独立 response join 为 0/12。重复原生 id 会被 IR 分配 canonical 后缀，原 id 保存在 `provider_call_id`，不能假定二者相等。既有批次各只有一个 run，不能代签 source/修订 child 共 parent 的关联。下一原生修订证据需同次请求/响应配对及真实 `provider_call_ref` 绑定；失败无响应也应通过实际 ProviderRun 归属关联，不能按时间/名称补造。原证据不改写，历史机制结论不扩展为未测的逐调用响应因果或实模证明。
- **交付首轮审查未接受**：worker 报告 148 application / 35 persistence 目标绿，leader 独立复跑 105 核心目标通过；但 `leader-atomic-delivery-boundary-red-confirmed.log` 为 **5 tests / 5 failures**。新引入的 `replay_without_persistence` 将 DB 不可用推断为内存模式，在事务外重试并发布成功；另有非终态 step 事件未提交、取消 error3 历史丢失、未保存的失败 TurnResult 被广播、无新结果的 step 重写旧结果。已要求整体删除普通/问题两处 fail-open 前提，沿唯一提交边界返修，不接受以旧测试无 DB 所有权为由绕开事务。此独立探针另补输入处置状态一致性和独立 Channel namespace 的写入正例，尚待运行，不提前声称红绿。

### CP4b 私有历史与原子交付局部门禁（2026-11-02）

- **交付边界已复核**：普通/问题的 DB 错误回放分支已删除；模型/工具在事务外执行，收到的 canonical/实际消耗与待提交交付效果分开。Interaction/trace、run/step、非 stream 事件、私有历史及 durable checkpoint 同事务提交，实际原文去重裁决先于状态推进，成功后才发布。保存失败时只发表诚实失败通知；不带未提交 TurnResult、不自动重做模型调用。取消晚到 error3、无新结果的 step、输入处置状态、独立 Channel 命名空间均有正式回归及 leader 反例。
- **替换失败回滚**：补查发现失败路径误用含 supersede 效果的 working state；`leader-atomic-delivery-supersede-red.log` 为 8 tests / 1 failure。已改用只含收到事实的 baseline，旧 pending/原候选保留，未提交的 `artifact_superseded` 不落库。原补充 probe 曾误用 `superseded_artifact_refs` 而未触发生产行为；已按真实 `supersede_artifact_refs` 更正后取得红灯，未把早先假绿当证据。
- **Then Make it Right**：`AgentRunPersistence` 统一 snapshot 投影和写入请求，Server 保留状态机、received/staged 转换及提交后发布；普通结果/问题、状态快照、压缩、问题答复共用 run/step/event/private/task 构造。非 stream 过滤单点化，checkpoint_version 由该模块统一提供；私有 JSON 仍由 AuthoringCheckpoint 编解码，无第二份 canonical 缓存、无新执行循环。新增投影行为测试 6 项。
- **测试设施修复**：首轮 full 为 2761 tests / 16 failures，集中在 4 个缺 Sandbox owner 的测试模块；实际目标复跑证实全部为测试设施问题，原断言保持。各模块持有唯一 shared owner，app/web 通过同一 `.ex` support helper 收尾，无全局 owner、无生产 test-aware fallback。helper 从 `.exs` 改为 `.ex` 消除 test_load_filters 警告，未改筛选规则。
- **最终局部门禁**：`artifacts/b71-resume/snapshot-gate/backend-gates.json` 记录 compile warnings-as-errors、**2768 后端 tests / 0 failures**、xref 无环、arch、I3 3/3、I1 4/4、I2 3 cases/3 pairs、I-CACHE 七点 covered/enforced、Credo 全部 exit 0。前端 typecheck/lint/**661 tests** 全绿；native 证据读取器 73 正式 + 3 独立 Node tests 全绿。leader 8 个交付边界独立复验通过；这些是局部/确定性证据，不签新修订 UI 或实模。
- **桌面构建/前端审计**：`snapshot-gate/frontend-audit.log` 为 27 pass / 0 warn / 0 fail，包含本机 Tauri app/DMG 构建成功；设计追溯 19 pass，未声称签名/公证或新 UI 场景通过。
- **最终统一扫描**：执行 `TASK_DONE_MANIFEST=artifacts/b71-resume/snapshot-gate/manifest.json bash scripts/ai_static_scan.sh --top 10`，退出 1；**18 pass / 2 fail / 0 skipped**，6 findings / touched 0 / blocking 1。Top10 实际为既有 gitleaks 4 项 false_positive（B65 nonce、B63 spec 标识、E2E spec 标识、Pencil 元数据）、1 项 accepted_risk（其他历史分支的 company-console 凭证处置）与修订 UI evidence pending。Credo/编译/架构/场景不变量/前端/Semgrep 均通过；未改长期处置或豁免。此前 quick scan 的 alias 与过期 manifest 已解决，剩余唯一 pending 是真实修订 UI，处置方式为完成新场景再复扫。证据 `snapshot-gate/static-scan.log`、`artifacts/static-scan/{top10.md,disposition.md,report.json}`。
- **仍未闭环**：工具确认的新作者动作运行与幂等链、请求/响应和 pcall 绑定、新修订真实 Tauri AX 场景、实际模型能力/工具流式/显式压缩产品入口、实模与 CP5。UI 门禁继续 pending，不能借用旧 planning-03/mission-01 结果。下一实现先补真实逐调用关联（已有 Result.provider_call_ref、execution ctx，IR 当前尚未保存该关联，slice_verify 仍只记录请求），再完成工具确认与修订场景；B71 不标 done。

### CP4b 逐调用关联开工检查（2026-11-02）

- **Contract**：VS-00L §16.9，现有 ProviderRun/Result 的 `provider_call_ref/provider_run_ref`；原生工具 id 与 canonical call_id 不合并，不新建执行身份或运行台账。
- **Invariant**：同次请求/响应/运行/assistant 通过已有执行引用关联；重试逐次保留；缺失/歧义不猜。JSON 恢复与三类 Provider 投影保持字节等价，日志上下文不串线，作者出口无内部元数据/推理。
- **Boundary**：novel_agent 的 Gateway/RequestIR 承接已有执行事实，novel_common LogContext/LLMLog 只管技术日志关联，application 的共享 checkpoint codec 保留元数据；test/support 负责 fixture 配对记录。domain/persistence 公共 schema 不增加新身份，web/frontend 无验收感知。
- **Consumer**：真实 Gateway adapter 调用、AuthoringTranscript 恢复、新修订 native 证据对账；直接 complete 无 ctx 的兼容调用仍明确未绑定，不冒充真实 AgentRun。
- **Proof**：Gateway 正常/失败/异常及嵌套作用域恢复；真实 HTTP 替身日志与 execution refs 一致；同 parent 不同 run 的 pcall 对账；协议首轮失败/末轮成功及重复原生 id；JSON 后引用保留且三投影不含这些内部字段；传输错误无假 assistant。然后完整后端与不变量门禁。
- **Acceptance Driver**：既有 native B71 外部 AX runner 补修订场景，读取真实 request/response、canonical 与 ProviderRun，按 pcall 关联后验证候选/回执/Why；本步日志接线不代签未运行页面或实模，产品验收感知为 no。
- **Exploration**：不物化新作品知识，只绑定既有真实调用与观察/校验历史；Base、used_context_refs、实际输入原文均不变，不加专用 packet。
- **当前核验**：桥 0 running / 0 queued，旧任务均已终态，未重派。已核实 Gateway 分配引用、Result 携带引用而 RequestIR 丢失关联，slice_verify 只记请求。上一轮属于实质进展，goal 继续 active。

### CP4b 逐调用关联实施与审查（进行中）

- **日志侧**：LogContext 仅在实际 Gateway 调用作用域绑定/恢复 pcall/prun，turn 切换清旧引用；LLMLog 配对记录及编码失败占位保留实际引用。SliceVerify 的 complete/execute 共用一次执行/记录路径，新增明确 fixture 格式、实际 result/error 与 ctx 引用，旧请求字段保留；直接 complete 无 ctx 不沿用 Logger 偶然残留。leader 独立复跑 145 项目标通过，属于本地 adapter/fixture 接线证据，不签网络或实模。
- **IR/恢复**：leader 先取得 6/6 属性缺失红，再独立复跑实现后的目标集通过。assistant 从实际 Result 追加可选 pcall/prun，JSON 恢复保留，三投影不输出内部引用，作者同名字样不删。引用拒绝全空白、非法 UTF-8 和非字符串；错误只含固定原因/字段名，不回显坏 payload。
- **集成测试审查**：首版 test helper 手写 Gateway.execute→Result.with_execution，未覆盖生产附引用路径，已退回改为 Execution.dependency/result_fn；只通过实际 event_sink 核对 terminal facts，不在测试里补引用。临时移除生产附引用会使两条测试失败，随后按字节恢复并复验；Execution 生产文件无净改动。日志/IR目标最新证据见 `leader-call-log-acceptance.log`、`leader-execution-refs-final.log` 与 worker review。
- **外部 verifier 首轮未接受**：三个 native consumer 已接显式 pcall+prun，而不再筛 parent 字符串；首轮 96 Node tests 与 141 mutations 虽绿，leader `leader-call-pair-boundary-probe.mjs` 仍取得 5/5 红：真实 raw_arguments+parsed arguments 形状被拒、额外未绑定 assistant 被忽略、canonical run/日志 work-session 冲突未拒、error 可混入成功内容。正在按真实 producer 形状和全量归属约束返修，不能以高分代签因果证据。
- **关联局部复验**：生产 Execution.dependency/result_fn 集成与安全引用边界通过独立复验，完整后端 `call-ref-full-backend.log` 为 **2801/0**。Mix 1.19 的 helper 文件发现规则实测表明仅改扩展名不足，现按默认 `_helper.exs` 约定命名；目录形式 1238 tests/0 且无发现警告，不加 ignore 规则。外部关联器经过第二组 3 个 producer/parent 边界红例修复，leader 8 个独立反例与正式目标共61项通过；新 helper CRAP<10、173 mutations 全 killed。native verifier 编排仍有17项高CRAP残差，须随真实入口覆盖/重构闭合，未豁免。
- **原生单批事实**：callrefs-01 因 worker PATH 缺Cargo在构建前失败（0调用）；共享工具链预检已修，leader独立测试通过。callrefs-02 构建成功但 worker 沙箱拒绝监督器 `ps`（0命令、0调用）；未绕过归属检查。leader确认进程/端口清理后，以单次本机授权执行 callrefs-03：真实AX driver成功、3截图，正式verifier拦下1项 `native_call_success_matches_canonical`，无新summary。`callrefs-03-join-diagnostic.json` 实测5 ProviderRuns/5配对记录/5实际消耗均同源，只有首判断的native_id不匹配；`callrefs-03-native-id-diff.json` 证实原响应只有name/arguments，无id。
- **原 id 缺省的契约纠偏**：已核验 Provider.tool_call.id 现役为 optional，缺 id 不能被 verifier 偷偷改成非法，也不能给 fixture 补 id 来凑通过。按 §16.9 实现显式空的 `provider_call_id` 来源与 pcall/prun + 响应内位置关联，保留旧失败批次；协议特定的 HTTP id 要求仍由 adapter 校验，不由本地 fixture 代签。首轮归一化仍有已标记调用绕过冲突分配、JSON 字符串键丢来源两项缺陷，leader 的三个独立红例复现后已退回修复，复验 3/3 通过；canonical 唯一性与原 id 缺失/映射分别保留。
- **原生逐调用基线（2026-11-02）**：全新 `b71-authoring-planning-tauri-native-cp4b-callrefs-04` 外部 AX 批次退出 0，summary **24/24**；5 ProviderRuns、5 配对请求/响应、5 consumed calls 与 canonical 全部绑定，其中 1 次原 id 未提供被明确计数。leader 已核对 checks、final 截图与 cleanup（remaining=[]）。这是确定性规划链路的当前原生证据，不代签修订/确认、HTTP 实模或文学质量；fixture 候选仍含测试标识与内部用语，不作为产品文案质量证明。旧 callrefs-01/02/03 证据不改写。
- **续行状态**：job `1adc3cfd-92d0-46f5-856a-9001e1b45a66` 及返修 `083b3ce5-1292-43f6-89f9-5c92667a49a5` 均 completed；2026-11-02 续行核验桥 0 running / 0 queued，无待恢复旧任务、无运行中原生批次，不应重派。Node verifier 的 17 项高 CRAP 残差、新修订/确认及完整门禁仍开放。
- **后续确认入口事实**：只读复核 `worker-confirmation-run-current-audit.md` 仍显示工具确认复用 source turn、丢 TES transcript、结果先广播后裸写；quality revision 的 lookup→start→receipt 存在两 Channel 同 key 竞态，receipt status 固定 running。无 reserve/update 接口、无 confirmation profile；需在后续统一作者动作受理/运行归属设计中闭合，不能用本轮 pcall 接线代签。

### CP4b 作者动作原子受理开工检查（2026-11-02）

- **Contract / Invariant**：VS-00L §16.10；receipt 唯一保存受理与 run 绑定，运行状态只读 AgentRun。启动前原子提交，重复动作零次新增执行，冲突/持久失败不广播成功；source/child 身份分离。
- **Boundary / Consumer**：application 统一受理/运行编排，persistence 既有 receipt 与 run/Interaction 事务，web 质量修订真实入口先消费；domain/agent/frontend 不增加另一套授权或运行状态。工具确认后续复用，采纳仍由 AdoptionWorkflow 管理。
- **Proof**：两个 Channel 同键并发仅一 run/一次执行；同键不同完整动作语义冲突；拒写 receipt 或初始 run 后零 Provider/零启动事件；已完成/失败运行的重传回执反映真实状态；源动作过期、错作品/会话、错目标与源权限扩张拒绝。先用真实数据库取得红，再实现并独立复验。
- **Acceptance Driver**：后续既有 native AX driver 的质量发现卡片修订场景消费该入口并核对 source/child、pcall、receipt、候选与 Why；本步后端/Channel 测试不代签真实页面。产品验收感知为 no。
- **Exploration**：不新增作品知识或 packet。实际修订继续使用当前会话投影与已接通的 AuthoringSession；动作来源只表达授权和 provenance，不把旧 run 权限/材料当作当前 Base。
- **实施分步**：先迁移已存在的质量修订新 run，去除 Channel 先启动后记回执；确认同一行为的 confirm/reject 原子消费、确认新 profile 和页面验收仍是本 slice 下一 checkpoint。当前只是设计与开工检查，不声明这些能力已实现。
- **前端消费者复核**：`WorkspaceChat.rememberAuthorActionRunAck` 当前仅凭 run_id 合成 running/executing/runtime_live=true，并优先用返回 turn_id 当 parent；这会把已完成重传和子结果错误投影为新运行。`handleAvailableAction` 对任意成功动作删除 resume pending，也会误把修订受理当原稿已解决。须在后端受理链验收后，统一消费既有 AgentRun 状态/已提交结果，保留原候选及跨会话回执边界；不以仅修后端 ACK 代签产品闭环。
- **首消费者逐调用接线依据**：leader 只读核验旧 `b71-first-consumer-tauri-native-cp4b-fidelity-03` 的真实 ACK/TurnResult/DB，三者都绑定 `run_mvxgly17_5`，是 completed bounded judgment_loop；缺口不是没有真实 run，而是 native reader 只支持 durable JOIN，以及旧库未含新私有列/旧日志未配对。证据 `leader-first-consumer-run-inventory.json`。下一步让共享 reader 先按完整身份读取私有 run，durable 再额外核验 task/ref，首消费者使用真实 ACK 的 run_id 接 §16.9 后跑全新批次；不得把 bounded 改 durable 或修改旧证据。
- **验收器结构审查**：worker `cb7965d9-2449-48b0-9baf-3f9cdf21104e` 已将 native verifier 按采集快照、证据读取/落盘、纯场景判据拆分。leader 独立探针先取得 1 正例通过 / 3 负例失败（观察早于调用、user 伪装调用、同请求重复 id）；返修后又从真实 RequestIR producer 取得 4 通过 / 2 失败（合法 validation_result 被误拒、空 id 被接受）。两轮均退回 worker 修复为同一完整 exchange parser，观察仅为其投影。最终 leader 的 6 独立例 + 正式目标 **71/71**；worker 全 Node **513/513**、目标 CRAP 最高 8、297 mutations killed。dryer 实测不支持 .mjs，无重复度分数；不是 GUI 重跑证据。失败与最终证据见 `leader-native-observation-*-red.log`、`leader-native-exchange-review-green.log` 及 `worker-native-exchange-review.md`。
- **受理链独立验收**：job `a7c68de6-f252-47ec-80d5-f1b2eaee5992` 已 completed，persistence 377/application 1240/web 158（合计 1775）tests 全绿。leader 的 `MIX_ENV=test mix run artifacts/b71-resume/leader-action-admission-boundary-probe.exs` 则 exit 2，4 例中 2 绿 / 2 红：子结果错绑、未知 JSON 键通过；真实运行进程丢失仍重放旧 running、未知 receipt 版本被降为旧记录接受。首轮 probe 自身模块别名失误的日志独立保留为 `leader-action-admission-probe-alias-failure.log`，修正后当前 `leader-action-admission-boundary-review.log` 才是产品红测，不混为根因。
- **本批恢复句柄**：受理返修新 job `bed0499d-75e7-419c-b78e-ef6701aa4a26` 正在执行并独占 Mix；要求复用运行事实读取/失活处置、向 ACK 投影既有 agent_run_state 与已提交结果，并补真实双 Channel/启动发布拒写证明。Node 首消费者 bounded 私有读取/pcall 接线 job `5b967aba-5b9e-4114-a2b2-6d923fa37f58` 独立执行，不运行 native。原子受理首轮、Node 两轮返修均已完成，不重派；这两个活动 job 沿原句柄等待，不并行启动 native/Mix/全扫描。受理修复仍未接受，前端尚未迁移，B71 保持 doing。
- **本轮 quick scan 的准确边界**：worker 执行 `bash scripts/ai_static_scan.sh --top 10 --quick` 为 16 pass / 3 fail / 1 skip；leader 读 raw 日志确认新增两个运行问题是误用旧 task-done manifest（stale）和 Semgrep 写本机日志被沙箱拒绝，不应直接解释为仅剩 UI evidence pending。其余 5 findings 为既有 4 false_positive / 1 accepted_risk，处置未改；前端单测被 quick 模式跳过。受理返修完成后须使用当前显式 pending manifest、可写的工具日志运行上下文重新完整扫描，不能把本次 quick 结果当完整门禁。
- **首消费者接线独立审查（续）**：`5b967aba...` 已 completed，worker 525 Node tests、CRAP 最高 8、108 mutations killed；leader 68 项目标复验通过，但新增真实临时 DB + WS 探针 3/3 红：共享 `turnFacts` 未把 ACK 绑定到 topic/join 生命周期，冲突 ACK 任选第一个，完成结果可来自另一 topic。返修 job `448a73f2-6232-4af6-86ee-a596bccac6be` 接管共享匹配器与探索事件作用域，仍仅 Node。真实 Phoenix 广播的 join_ref/request_ref 为 null（已核 callrefs-04 原 transport），修复不能误要求广播复用请求 join_ref。证据 `leader-bounded-ack-binding-probe.mjs` / `leader-bounded-ack-binding-red.log`。未跑新原生批次。
- **前端迁移设计已核实**：现有 `deriveWorkspaceRuntimeState` 已用真实 resolved 集合覆盖旧 pending；删除 `handleAvailableAction` 的无条件 pending 移除即可恢复单一事实来源，不新建修订专用候选状态。ActionResult wire 类型应落既有 schema/codegen，运行片段复用 `agentRunStateWire`、结果复用 `turnResultWire` 和既有 upsert/merge；不得自行构造状态或用 child turn 当 parent。回执消费核对提交时的 work/session、当前连接及 run/source 归属，处理终态重复和迟到结果。已阅读 UI 46 §9.8 及 Pencil `EYiyl`/`dxUhh` 对应 frame 内容；不改布局、不新增验收 hook。该前端实现待受理返修交付后启动。

### CP4b 动作回执前端消费者开工（2026-11-02）

- **Contract / Invariant**：VS-00L §16.10、UI 46 §9.8、既有 AgentRunState/TurnResult wire；运行事实不由 run_id 推造，source/parent/child 不混淆，修订不隐式处置原稿，迟到回执不跨作品会话。
- **Boundary / Consumer**：foundation JSON Schema → 既有 frontend codegen → socket 回执读取 → WorkspaceChat 的真实动作入口；复用运行态/结果 parser 与已有合并函数。后端正在独立返修，已确认新的 `agent_run_state/turn_results` wire 字段，前端可并行实现；此执行顺序不代表后端已验收。worker 不碰后端/原生 driver，Mix 仍单一所有者。
- **Proof**：完成/失败/失活回执不得变成 running；同 run 重传不新增作者消息或重复工作回合；运行态与结果错绑/当前会话切换拒绝；修订后原稿仍 pending，真正 resolved 结果仍通过已有投影清除；schema/codegen/typecheck/lint/组件与行为测试。
- **Acceptance Driver / Exploration**：后续 native AX 从真实质量卡选择 finding 并点击修订，核对回执、唯一运行回合、原稿/修订稿、Why 和逐调用证据。本步不新增作品知识/packet，不新增产品验收感知逻辑，局部前端测试不代签 native。
- **首消费者局部收口**：shared bounded/private reader、pcall、WS request/broadcast/探索归属与无 scope 兼容清理已完成；leader 最终 **91+3** tests 全绿，worker 完整 Node **548** tests 全绿。原生预注册 `call-ref-native-preregistration-05.json`（首消费者 bounded、1 批、无自动重试、仅隔离测试库/本批应用）；待所有代码写入与 Mix 工作静止后执行，不用旧批次代签。
- **受理返修超时后的独立核验**：`bed0499d-75e7-419c-b78e-ef6701aa4a26` 到 1800s 被桥终止，无最终交付；leader 只读 ps 确认无残留 BEAM 后接管验收，没有重派整项。已落盘代码使原 4 例全部通过，但扩展的 `leader-action-runtime-write-probe.exs` 为 5 例 / 1 失败：runtime-lost SQL 拒写以 Exqlite.Error 穿出 Channel。随后 `leader-action-bounded-crash-probe.exs` 1/1 红，直接观察已受理 bounded 子进程被 kill 后公共 AgentRunSupervisor 的 DOWN(:shutdown)；根因是沿用 transient 旧 init 自动重启，与 bounded 无执行恢复契约矛盾。故前述 full log 的 supervisor 缺失不能直接归因于超时：完整回归中断/失败事实保留，须在生命周期修复后重跑。不得据原目标测试绿签收。
- **前端独立核验**：`617816bf-8281-4b7e-b809-6d51e78f312e` completed；schema/codegen、typecheck/lint、684 前端 tests 通过。但 leader `pnpm exec vitest run --config ../artifacts/b71-resume/leader-action-receipt-vitest.config.mjs` 得到 2/2 红：trigger/source 与 parent 冲突被 fallback 掩盖，带尾空格的不同 run_id 被 trim 成同一身份。另读实际组件确认 duplicate 在 scope 检查前写 UI、consumed=false 仍返回结果、revision finally 无 scope 保护；三条源码字符串测试不能证明异步行为。已退回将真实提交/交付责任收拢、以延迟 Promise 的可观察效果替代字符串断言，原稿仍只由服务端 resolved 事实处置。
- **当前活动句柄（本节为最新恢复入口）**：`1f0edaec-37b2-49f8-b1ce-0a475443cc0f` 处理 bounded owner 生命周期/失活错误边界并独占 Mix；`a8a9c176-673c-4cc2-bcdc-85ab73976af3` 处理前端身份/异步交付返修，仅 pnpm/Node。最近 dsh list 均确认 running，不重派。原 bed 已 timed_out；617816、448a73、909ef6 及更早首消费者/验收器任务均终态。新 native callrefs-05 只预注册未执行，待二者验收、代码静止后运行。
- **验收设计同步与剩余核对**：首消费者现役 scenario 已追加 bounded 私有历史、真实 WS owning scope、逐调用配对和持久证据要求，旧批次仍只读。另需在续行/角色/规划三个 durable consumer 的调用声明中显式要求 persisted run_mode=durable：当前共享 reader 支持两模式，只有首消费者声明了 requireRunMode；规划 outcome 已核实际 record.mode，但另两者仍有旧的隐含 durable 前置，应在新原生复验前补为明确约束，不能因支持 bounded 而削弱旧场景。
- **bounded 生命周期局部收口（2026-11-02）**：`1f0edaec...` 已 completed，bounded owner 改 temporary，失活持久边界区分已终态/缺失/拒写，join 与 receipt 共用明确错误；未改 cleanup 吞监督器退出。worker persistence 378/application 1244/web 168（1790）tests 全绿，compile-Werror/format/Credo/xref/arch 通过。leader 独立复跑 `leader-action-runtime-write-probe.exs` **5/5** 与真实 kill 的 `leader-action-bounded-crash-probe.exs` **1/1**，均 exit 0，日志 `leader-owner-runtime-write-final.log` / `leader-owner-bounded-crash-final.log`。durable 仍保留既有策略，未代签自动恢复；当前无 worker 持有 Mix。
- **前端第二轮审查**：`a8a9c176...` completed，身份原字节/显式 source 冲突 2 例已由 leader 复验通过；worker 692 tests 通过。但 `leader-action-delivery-probe.test.ts` 又取得 **3/3 红**：duplicate 跳过事实消费而不刷新 completed/child，duplicate 绕过来源校验，null 结果成员使交付抛错无法 settle。已退回移除“duplicate=不消费事实”的错误分流，保留统一校验与幂等 merge/upsert，不以丢事实避免复活。
- **当前活动句柄更新**：前端交付返修 `0deda175-e1b7-4152-8889-ec4b76eefb15` 正在执行；durable 场景声明收口另派 `b71-explicit-consumer-run-modes-v1`（见当前 bridge job）。两者均不使用 Mix，不启动 GUI。上一“当前活动句柄”中的 1f0edaec/a8a9c176 均已终态，不重派。callrefs-05 仍只预注册；待源码静止后由 leader 执行，B71 不标 done。
- **当前运行核验**：durable 声明 job `669db97b-d223-4884-9fc7-02b052b6179f` 已 completed，三条声明 durable/首消费者 bounded 均明确；leader 43 项历史/consumer 复验通过，worker 全 Node 549 通过。主线程已启动独立全量 `MIX_ENV=test mix test`（exec session `15247`，日志 `leader-admission-full-backend.log`），此时由主线程独占 Mix，不能并行启动 native/其它 Mix；前端 `0deda175...` 独立继续。首次新原生批次仍未运行。

### CP4b 当前局部验收与原生输入取证（2026-11-02）

- **当前代码的局部验证**：前端 `0deda175...` 已 completed，移除 duplicate shortcut、统一校验和事实交付、对坏 envelope/数组/成员安全收口。leader 的 delivery 3 例与 identity 2 例独立全部通过；文案另经 `1a3c5879...` 去除对不可核验回复的“已受理”断言。主线程完整 backend **2837 tests / 0 failures**、frontend typecheck/lint/**703 tests** 均 exit 0；两条 exec session 15247/9584 已结束，当前无 Mix owner。worker 纯前端边界 CRAP 最高 9、dryer 无候选、mutation 92 killed，均为局部门禁，不代签 DOM/native。
- **callrefs-05 真实失败**：按预注册启动首消费者 bounded 新批次，构建与窗口启动成功，但输入阶段 `composer_text_incomplete:b71:got=0:want=26`，driver/批次 exit 1，未形成 summary。leader 查原 WS/隔离 DB：**0 user_message / 0 interactions / 0 AgentRun / 0 ProviderRun**；cleanup remaining=[]。旧批次证据保持原样，没有自动重试。本次是输入驱动自检失败，不能据此判产品主链失败。
- **只读审计**：`2a74a8b7-9906-4399-b8a3-c89e477e2c85` completed，报告 `worker-native-input-ownership-audit.md/json`。成功/失败前后本批 AX/截图字节相同；灰标题栏不能证明具体 focus/IME/TCC 根因。代码已证实：按 bundle/name 首匹配、未核本批 app_path/PID；activate 返回被忽略；type/key/鼠标 fallback 使用全局 CGEvent，缺真实前台/焦点/权限证据。后续首先补外部输入归属与取证，不修改产品输入逻辑、不旁路 Channel、不操作 Codex/其它应用或系统权限。
- **完整统一扫描**：`TASK_DONE_MANIFEST=artifacts/b71-resume/admission-gate/manifest.json SEMGREP_LOG_FILE=.../admission-gate/semgrep.log SEMGREP_SETTINGS_FILE=.../admission-gate/semgrep-settings.yml bash scripts/ai_static_scan.sh --top 10` exit 1，**18 pass / 2 fail / 0 skipped**，6 findings / touched 0 / blocking 1。Semgrep 及所有编译/架构/I3/I1/I2/N-NARR/I-CACHE/前端门均通过；失败是 gitleaks 的既有 4 false_positive + 1 accepted_risk，以及明确的修订 UI evidence pending。未改长期处置/豁免；旧 stale manifest 与日志权限失败已解决。快照在 `artifacts/b71-resume/admission-gate/{static-scan.log,report.json,top10.md,disposition.md,manifest.json}`，新原生输入/修订/确认仍未闭环。

### CP4b 外部原生输入边界开工检查

- **Contract / Invariant**：消费既有 B37 wait ledger、run ready/app_path 与原生证据协议；输入必须属于本批明确的应用/进程。API 调用返回不等于已激活/已聚焦，不得在无法确认目标时盲发全局事件；旧失败证据只读。
- **Boundary / Consumer**：仅 `scripts/lib/native_ui` 的 Swift/Node 外部驱动及测试；`NativeScenarioHarness` 为真实消费者。frontend/apps 与系统配置不改，不添加产品验收 hook。
- **Proof**：纯目标/输入策略与事件投递适配的行为测试覆盖错路径/PID、多义、激活未确认、权限/焦点失败时零投递；真实 Swift 编译、Node 回归。SDK 已核 AXIsProcessTrusted/CGPreflightPostEventAccess/CGEventPostToPid 声明，但当前没有真实输入故障根因结论。
- **Acceptance Driver / Exploration**：修复验收后另预注册一批同一真实 Tauri 入口，保留输入前后归属/激活/焦点/权限/返回证据，仍以 AX 文本完全一致和真实 WS 为准；不以投递 API 成功或单测代签。此工具不物化作品知识，Exploration 不适用。
- **外部输入首轮审查**：`d34fca47-b9ba-4004-b687-f11e51f9bf9e` completed，已改 exact path/PID target、输入证据与 CGEventPostToPid，Swift 编译/41 新用例/590 Node suite 通过；但 mutation exit 3（9 survivors），不能标门禁绿。leader `leader-native-input-boundary-probe.mjs` 为 **2 正例通过 / 5 负例失败**：truthy 非布尔权限被授予、probe 覆盖固定 target/request、同代重新绑定 PID、非法 PID、错误详情含输入文本。另查本机 NSRunningApplication.h 证实动态属性需主 runloop 轮次更新，当前 usleep 激活轮询不足；不是 callrefs-05 根因已实证。已派 `b71-native-input-boundary-review-v1` 返修上述统一边界/未杀死变异，不启动 GUI。
- **确认基础只读准备**：`73a91158-768a-4347-a553-cecf7f6c981a` completed，报告 `worker-confirmation-admission-foundations-audit.md/json`；未测试/实施。核实无 behavior_id 持久聚合入口、BehaviorState summary 丢 resolution/精确终态、取消 reduced TurnResult/自由字符串 trace、确认合成文本被当作者原话、质量修订 origin_frame_ref 与实际 child frame 不同源、AU04 仍为 Chromium driver 而非原生 AX。均需后续契约/真实消费者收拢，不能由当前修订受理局部门禁代签工具确认或 CP5。
- **最新恢复句柄**：当前仅外部输入返修 `5d9b5e94-9a8f-448e-b0b4-fed1d67ea586` 活动（幂等键 `b71-native-input-boundary-review-v1`，仅 Swift/Node 编译与纯测试，禁止真实 GUI/输入）。d34f/73a/2a74/0deda/669db/1a3c 及更早任务均终态，不重派；全部 root Mix/scan/native exec 已结束，无运行中应用批次。先沿本 job 等待并独立验收 7 例及实际 adapter/主 runloop 边界，再决定新的单批原生取证；callrefs-05 已用尽其单批，不自动重试，B71 仍 doing。

### CP4b 行为快照与确认基础开工（2026-11-02）

- **Contract / Invariant**：VS-00L §16.11、既有 VS-03 BehaviorState；新快照 JSON 往返保留精确生命周期、constraints/resolution，终态不得被非法字段或默认值恢复成开放；旧数据不回填事实，兼容 status 不扩枚举。
- **Boundary / Consumer**：novel_domain 的纯 codec，以及既有 TurnResultBuilder/AdoptionWorkflow 消费与测试。无新表/迁移、无第二运行或行为台账，不改权限/active-history 分流。先读 domain mix.exs/同目录并完成编译基线。
- **Proof**：实际 snapshot→JSON→from_map 的七类生命周期及解决细节；原字节引用保留；显式非法/冲突状态不 fallback；旧状态可识别边界和已有消费者回归。局部验证不签当前确认入口或 GUI。
- **Acceptance Driver / Exploration**：后续 AU04 场景由原生外部驱动经过真实确认/拒绝入口验证持久终态、0 调用拒绝与新 run。当前只修现有生产者，不新增作品知识/packet，不加产品验收感知逻辑。
- **审计结论纠偏**：旧 origin_frame_ref 迁移已由 B01 原小节承接且待作者迁移裁决，B71 不私迁旧列或造空 frame。另已读 `TraceWriter.record/4` 与 `attach_behavior/3`：`no_behavior_opened` 只说明不新开行为，不能据此断言它与关闭旧行为冲突；后续优先复用合法裁决/trace 路径，不仅因没有 cancel 枚举就发明新类型。旧取消 reduced TurnResult/持久顺序问题仍真实存在。
- **callrefs-06 新证据**：输入边界返修 `5d9b5e94...` completed，leader 57 Node tests + 真实 Swift core 纯行为/编译独立通过，worker mutation 191/191 killed。新批次 `b71-first-consumer-tauri-native-cp4b-callrefs-06` 仍 exit 1，但已明确是 Swift→Node 契约错配：实际 focus 前 frontmost.pid 与目标 PID 7399 一致，AX/post 权限 true，Node 却读取 Swift 未产生的 `activation.frontmost_pid` 而报 not_frontmost。第二缺陷是 result 日志记录了事前 probe 的 activation，丢了实际操作返回。leader `leader-native-probe-wire-probe.mjs` 2/2 红；原批次 0 interactions/AgentRun/ProviderRun、cleanup=[]，未自动重试，不据此调整系统权限。
- **最新活动句柄**：`84c1b007-dfcb-4004-bf42-efdabcf674cf` 修跨语言 probe/result 契约及真实 producer 测试（仅 Node/Swift，不 GUI/Mix）；`3f9ae842-e6cf-4df5-a341-24c30a250730` 实现 §16.11 行为快照保真并独占 Mix。5d9b5 及更早任务均终态；native exec 44978 已结束失败。先沿两个现有 job 等待、验收，不重派，不并行启动新 native。
- **跨语言边界收口**：84c1b007 已 completed；Swift 的真实 `probeEvidence/operationEvidence` producer 经纯 seam 输出 JSON 后由 Node 消费。观测只认实际 top-level `frontmost`，不再读不存在的 `activation.frontmost_pid`；result 证据保留实际操作返回。leader 独立 **69/69**（含 7 条边界、2 条真实形状回归及 Swift seam）通过；worker 全 Node 609、mutation 204 killed。旧 leader7 的手造 facts 字段曾与真实 producer 不符，只迁移了该 fixture 一行，断言未放宽；leader 已复核。未签新 GUI，05/06 旧证据未改。
- **行为 codec 首轮审查**：3f9ae842 已 completed；实际 summary/JSON/from_map 与现有 TurnResultBuilder/AdoptionWorkflow 已接完整 lifecycle/constraints/resolution。leader 独立七态 JSON 正例通过，但 `leader-behavior-codec-boundary-probe.exs` 3 例 / 2 失败：resolution/ref 冲突被忽略、纯空白 behavior_id 被接受。未将 codec 标为收口；返修只处理统一边界，不改变状态策略或旧记录。
- **最新唯一活动句柄**：`c467f300-ca3a-4c25-ad5e-e5a3ee994c38`（`b71-behavior-codec-reference-review-v1`）独占 Mix，处理上述两个 codec 边界。84c1b007/3f9ae842 均终态，不重派；无运行中 native。完成并独立验收后才创建下一批原生取证；B71 仍 doing。
- **引用三态复审**：c467f300 completed，leader 原 3 例和既有消费者目标已通过；补充 `leader-behavior-reference-presence-probe.exs` 的完整 JSON 矩阵仍 exit 2（内层 ref 非空、外层显式 null 被接受）。问题是 boundary helper 将 absent/null 过早归并，不是又一个特殊值缺 if。当前返修 `4288b3d6-bd5c-491c-b86e-5b53a7a71590` 独占 Mix，按 absent/null/value 三态解析后统一验证；禁止改矩阵或放松断言。callrefs-07 已预注册但未启动，须待本轮验收、源码静止后执行。
- **当前收口事实**：4288b3d6 completed；leader 原 3 例与完整 presence 矩阵均 exit 0，worker domain 441 / application 消费者 50 通过，未改兼容枚举/旧记录。随后新原生 `b71-first-consumer-tauri-native-cp4b-callrefs-07` exit 0、**19/19**：真实窗口完成全章请求，3 ProviderRun/3 配对请求响应/3 consumed calls 与私有 canonical 同源，2 次探索（offset 0/6000），保持 bounded；12 条输入事件、0 拒绝，全部为本批 PID 44836，真实 activation requested/returned/confirmed 已落证。leader 已看最终截图、checks 与 cleanup=[]。这是确定性首消费者闭环，不签修订/确认或实模；05/06 失败证据保留。

### CP4b 新修订真实页面开工检查

- **Contract / Invariant**：VS-00L §16.7–16.10、VS-00E CP3、UI 46 §9.8；质量卡动作创建新 bounded run，协议纠错共享两次调用上限，原稿保留、局部范围外字节不变、无自动采纳；Source/child、真实 pcall/response、receipt 与 Why 精确绑定。
- **Boundary / Consumer**：先补 test/support SliceVerify 的合法局部修订响应及仅测试环境的首轮非法响应模式；通过现有 Application/Gateway/NativeToolExchange 实际消费者验证。外部 native driver 从真实档案章节生成草稿，再点击真实质量卡，不在产品增加 hook/数据修补或验收分支。
- **Proof**：首轮 invalid_items 的原响应与 failed validation 保留，第二轮通过且恰 2 个真实 pcall；非 finding 范围的原文原字节保留。然后 native 关联源运行与新修订运行、候选/回执/私有历史、Why 窗口零调用和 canon 快照；不能用旧 browser p1 或首消费者 summary 代签。
- **Acceptance Driver / Exploration**：复用已验证的 NativeScenarioHarness、现有 `seed_p1_prose_revision_candidate.exs`（只种已采纳章节计划）及 B71 私有历史/调用/canon 证据模块。场景注册 `b71-authoring-revision`，原始来源也从页面生成；随后另覆盖对话 pending revision，二者仍属完整 B71。不新增作品知识/packet，模型材料仍来自已授权原稿/质量发现和当前投影。
- **最新活动任务**：`394b7072-9637-4c48-befd-38e7aa1a1d71` 实现 test/support 的合法局部修订与首轮 invalid_items / 第二轮通过 fixture，并独占 Mix；`5155bc1e-e234-4f83-862a-c80326962b93` 实现新 native driver/verifier 与运行注册，仅 Node/脚本，不 Mix/GUI。两者均不启动真实批次，不重派旧任务。callrefs-07 已完成并清理，当前没有 native 进程；待两个交付验收后再预注册质量修订原生批次。

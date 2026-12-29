# B82：B71 G2/G3/G5 黄金切片证据补证（Responses/Anthropic 实模 + 逐片真实证据）

- 状态：**doing（G2 冻结 Strata 批次通过；2026-11-13 作者选 A：用 Splash 补 G3/G5 Chat wire 证据；Responses/Anthropic 保留官方凭证条件）**
- 来源：
  - 作者 2026-11-08 同意：B71 后续候选「G2–G6 切片补证」需独立任务文档、新冻结预注册后执行（原记录见 [B71](B71-provider-message-fidelity.md) 与 [NEXT](../NEXT.md)）。
  - B71 2026-11-08 实模批次 `b71-first-consumer-live-cp4b2-iq3s-01` 的 required_mechanism 8/8 通过。后续原生批次的实模报文复核与待补证项见 [B71 完成度复核](B71-provider-message-fidelity.md#2026-11-11-b81-交付后的完成度复核)。
- 边界与承接：
  - **G6 不由本任务承接**：ADR-0035/B81 落地后，压缩后真实请求应在真实多轮会话中取证（[B81](B81-session-canonical-authoring-history.md) CP5）；本任务不构造异常路径或单 run 多回合场景。
  - 本任务承接 G2/G3/G5 的真实证据补证，以及 Responses/Anthropic 官方凭证到位后的实模矩阵（与[B83](B83-vendor-stream-options-matrix.md)区分：B83 是 `stream_options.include_usage` 接受度矩阵，本任务是黄金切片请求字节/流式/缓存/多轮证据）。
- 范围（每个切片独立预注册、独立批次、如实登记）：
  - G2：作者在真实页面指定章节，核对读完的范围、待保存的局部候选及前后已保存正文。技术侧核对观察进入下一次真实请求的来源、覆盖与该次使用声明。
  - G3：失败的校验以同一 call ID 和 reason code 进入下一次实际请求，核对作者原话未被追加伪纠错，修正受预算和权限门控制。能力门、有限模式和路由拒绝另按 VS-00L §6 取证。
  - G5：实际采纳/放弃后的处置事实与后续请求逐项对账，核对新 run 的授权边界、历史调用的处理和 canon 变更（已有确定性真实页面证据）。
  - Responses/Anthropic 实模：凭证到位后按冻结预注册执行，记录真实 body/usage/流式终止。
- 非目标：不重跑换分、不调判据/窗口/K、不把确定性证据冒充实模、不代签 I10；不在本任务修改产品代码（若发现问题另立修复）。
- 验收：每个切片有冻结预注册 + 批次证据 + PASS/FAIL 判定；失败按纪律只读保留并登记根因；真实模型/页面/机制分层报告。
- 依赖/阻塞：G2/G3/G5 各自按冻结预注册使用真实模型与页面驱动窗口。Responses 实模需官方凭证。作者确认当前没有 Anthropic 账号，Anthropic 官方实模保留为条件项，待有可授权的账号和凭证后复验。三类 wire 的确定性证据仍按各自已验证范围记录。
- 恢复入口：`tasks/NEXT.md` → 本任务；批次证据在 `artifacts/`；B71 原任务保留历史上下文。

## 三种协议的实际验证

**四层落实与验收**　用真实供应商交换核 G3 参数被拒后的补正，以及 G5 作者决定后的接续。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创理解拒绝原因，仅补真正缺少的依据，按作者实际决定接写。 | 模型不把被拒动作或仅收到输入说成已生效。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 按协议核原生工具身份、声明范围、真实实参、响应终止与结果配对。 | 补正落在合法参数范围，不能靠模拟调用认定模型自主纠正。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | 对比拒绝前后、采用或舍弃前后，后继请求中的资格与正式版本。 | 保留同一输入和来源可追溯性，不以其他批次的请求填空。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 分开模型返回、业务办理、作者选择与正式读回。 | 拒绝不产生写入，真实已办只生效一次，不因流结束失去结果。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　复用符合条件的 R19 证据。分别给出本机 Chat 与官方 Responses、Anthropic 的真实证据及缺口，缺凭证不代签，保留 G2 原范围。

同一份合法 IR 经真实 Gateway 选择协议。G3 关注被拒参数后的真实纠正及权限；G5 对照作者实际采纳/舍弃后的下一请求和正式事实，先比 R19 已有证据。Responses、Anthropic 的原生工具 ID、流式终止和用量须来自相应真实供应商。历史预注册的目标、预算和失败保持，退役 runner 的参数不决定新工具设计。

## 正式预注册准备

### 2026-11-13 作者选 A：Splash 补 G3/G5 Chat wire

- **决策**：作者选择 A——用 Splash（`local/Q4-PLE4`，OpenAI-compatible Chat wire）补 B82 的 G3/G5 真实证据；Responses/Anthropic 实模继续等官方凭证，不伪造。
- **范围**：G3（失败校验同 call ID/reason 进入下一请求、作者原话不追加伪纠错、修正受预算/权限门）；G5（采纳/放弃处置与后续请求对账、新 run 授权边界、canon 变更）。G2 已 done，不重跑。
- **预注册**：各切片独立冻结（provider=Splash、model=local/Q4-PLE4、入口、种子、预算、证据目录）；先冻结后执行，失败只读保留。
- **边界**：Splash 只覆盖 Chat Completions；Responses/Anthropic 未测项登记为未验证；不把确定性证据冒充实模；I10 不代签。
- **下一步**：冻结 G3/G5 的 Splash 预注册，再跑真实 Tauri 批次。

沿用 [VS-00L §7](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#7-六类黄金请求)、`native_b71_batch.sh` 及各既有场景判据。每批冻结 provider/model、入口、作品种子、作者动作、最大调用与重试预算、证据目录和结果条件。模型未触发目标行为、页面未推进或证据缺项均按实记账。

| 批次 | 入口和可复用证据 | 正式判据 |
|---|---|---|
| G2 | 沿用已采纳正文分页场景及现有 Tauri 工作台。 | 从可见作品、章名和原文选定目标，按当次页面反馈核对全章范围、局部候选及保存前后的正文。技术侧另行对账每页观察进入下一请求及同次使用声明。 |
| G3 | 复用原生创作/质量修订入口。B81 已取到判断与质量复核的失败校验报文。 | 按可见反馈核对本次处理结果。另行核对同次调用的下一请求原生校验结果、逐字一致的作者消息、修正预算和权限。若模型未触发失败或未产生后续请求，登记缺证。 |
| G5 | 复用已有候选的采纳、放弃和后续讨论入口。 | 按可见候选定位实际采纳或放弃动作，核对页面回执和后续讨论。另行对账新调用授权、处置回执及持久化正文。 |
| Responses / Anthropic | 复用现有 Request IR、adapter 原生投影和真实页面证据入口。当前 B71 Tauri runner 仅有确定性替身及 Strata 模式，凭证到位后先核对接入与证据读取路径。 | 各自检查实际原生 body 的工具调用/结果 ID、流式终止及 usage。缓存可观测时记录命中数据，作者预览按实际 writer 增量和同一回合页面采样核对。 |

当前段是取证准备。正式批次启动前按上述要求冻结实际值。Strata 历史日志的 SSE 响应占位符只能佐证使用了流式传输，G2/G3 的逐调用响应来源需另有同源证据。页面、请求、模型行为与作者可见结果分别核对。

### G2 批次输入对账

2026-11-11 12:05 CST 只读检查本机 Strata。模型列表返回 `iq3_s`，原生接口报告 `mode=real`、`loaded=null`。此结果只用于预注册准备，批次开始前需再次核验。

`b71-first-consumer` 的现有种子创建两章同名章节。第 01 章只有计划，第 02 章才有已采纳正文。当前实模驱动的默认输入指向第 01 章，适合原有创作场景。G2 专项保留现有种子和工作台，预注册输入明确指向第 02 章，先核对已采纳正文，再给出待采纳的改写候选。

拟用作者输入：「请先读第02章《灰烬中的手印》已经保存的正文，前后都核对一下，再把发现的重复写法改成一段候选给我看，先不要保存。」若作者输入、选章、读取到的正文版本或分页覆盖不满足预注册条件，该批只保留实际证据。成功观察进入请求、该次调用的模型自报、以及候选仍待采纳分别记录。

外部 runner 通过 `B71_LIVE_PREREGISTRATION` 读取现有 B71 JSON 形状。单场景的 `scenarios[0].message` 保存作者原文，`scenarios[0].evidence.dir` 与本批目标目录一致，`model.provider` 和 `model.model` 与本批 Strata 配置相符。runner 在启动前一次读取并校验源文件，随后将同一快照封存为批次内的 `preregistration.json`。发送前和验收时复核保存的模型、原文与 SHA-256，提交后由实际页面上的本次作者消息确认送达。原有实模创作场景沿用其默认输入。

隔离 shell 验证覆盖两条路径。启动期间把预注册源的第 02 章改为第 99 章，封存副本仍逐字等于启动前原文。单槽返回空模型列表时，冻结批次在 runner 启动前退出。证据见 `artifacts/b71-audit/2026-11-11-frozen-input-shell-proof.jsonl`。正式 G2 的预算、场景判据和批次启动授权另按上表办理。

#### G2 专项验收边界

12:48 CST 再次只读核对 Strata，`/v1/models` 仅列出 `iq3_s`，原生单槽为 `mode=real`、`loaded=null`。启动时仍由 runner 复查该条件。

现有 live 入口在模型未调用工具时会将观察相关判据记为 `null`，通用机制报告仍可通过。专项 G2 要求成功分页观察实际发生，并把同一次 Provider 执行的响应、canonical 工具 ID、紧接的下一请求和使用声明关联。已有确定性全章核对的工具交换和续页读取判据可复用。它要求的固定探索收尾属于原场景，专项 G2 仍以作者请求中的待采纳改写候选为出口。

第 02 章的已采纳稿由既有种子建立，7000 字符分别覆盖 1–6000 和 6001–7000。两页按实际落库的 draft 版本、范围和报文正文对账。模型只声明章节引用且该引用同时存在于 Base 时，可以核对引用边界，页级观察使用仍需页对应的证据。

冻结 live 入口复用 `bindNativeCalls`。它以 ACK 对应 run 的完整归属读取 ProviderRun、canonical 和日志，逐调用核验原生 ID 与参数字节，并只把已绑定的本 run 记录交给机制判据。报告中 `measured.native_call` 记录执行引用和 SSE 工具对账数量。占位、缺响应、错属和带 Strata 标签的替身记录均不能满足该入口。分页、候选与页级使用的独立核对见下。

#### G2 首批实模结果（2026-11-11）

作者明确允许实模验证后，冻结 `artifacts/model-contracts/b82/b82-g2-iq3s-01-preregistration.json` 并执行一批 Strata `iq3_s`。原始批次为 `artifacts/slice-verify/b71-first-consumer-live-b82-g2-iq3s-01/`，独立判定为 **G2 未通过**。通用机制报告 10/10，其中两次实际 SSE 工具响应和 canonical、ProviderRun 全部对账，作者未采纳且 canon 保持原样。

- **页面时序**。Tauri 输入等待 994 ms，投递原话用时 1886 ms，发送至 ACK 26 ms，ACK 至后端终局 8929 ms，等待账无错误。发送后截图显示「进行中 · 创作」及任务调整区。最终截图和 AX 显示「失败」、顶部「无任务」、普通输入区和无候选，未出现待作者回答控件。欢迎文案仍提到 LM Studio，实际 Provider 由本次 Strata 请求和单槽证据确认。
- **查询与回流**。模型第一次以标题查询 `chapter_read`，遗漏已知章序，产品返回两个同名目标的歧义观察。该观察以同一个 call ID 原样进入紧接的第二个请求。它携带匹配信息，合格正文页数为 0。
- **目标授权**。第二次模型绑定正确第 02 章并请求 `revise_adopted_content`，同时将其解释为整章替换。按原始作者文本复算，`ChapterRevisionScope` 仅授予 `:target_segments`。现有字面目标解析把「发现的重复写法」当作待定位原文，因未命中返回 `:target_missing`，writer 未启动。页面只提示核对当前候选，作者看不到应补充什么目标。该缺口沿 [B28](B28-whole-chapter-revision.md) 的章级修订边界处理，保持作者授权约束。

两次 Provider 调用低于本 run 的 33 次预算，页级自报、正文分页及待采纳候选均缺证。Strata 已卸载，窗口进程已清理。本批原始文件保持只读，逐项判定、时间戳和清理结果见 `artifacts/b71-audit/2026-11-11-b82-g2-iq3s-01-verdict.json`。

#### 历史分页的技术对账

复核三份现有档案。确定性原生批次 `b81-snapshot-versions-final` 两页均与 revision 2 采纳稿和紧接的 Provider 请求等值。历史实模批次 `b81-c7-c8-03` 的第一页来自该 run 的第 4 次 Provider 启动，前面还有问答和探索。两页的正文和紧接请求均能对账，版本字段缺失。B82 首批无目标正文页。逐项对照见 `artifacts/b71-audit/2026-11-11-g2-archive-page-facts.jsonl`。

原生执行的工具名为 `judgment_decision`，观察内容才标记 `chapter_read`。按每页的 canonical call ID 定位在先 assistant，再用其 Provider run/call 双键查找实际 started 和下一次请求。此前问答的调用保留在顺序中，页序本身不承担调用身份。

首批诊断使用隔离库中的目标章和采纳稿对账。复验两页同源正例、实模档案的版本缺失、B82 首批无页，以及从紧邻请求删掉观察而仅留下后续回放的反例，见 `artifacts/b71-audit/2026-11-11-g2-page-gate-archive-proof.jsonl`。新版页面入口按下文的作者可见规则判定。

首批冻结文本将种子传入的 revision 1 误记为落库版本。实际 SQLite 中第 02 章唯一采纳稿是 revision 2，因为 `Draft.changeset` 经过现有的 `optimistic_lock(:revision)`。原始预注册保留原值，首批未通过结论保持。后续批次按已持久化的版本冻结预期。读侧从该版本核对同一页的 canonical 和下一实际请求。对账见 `artifacts/b71-audit/2026-11-11-b82-g2-seed-actual-revision.json`。

#### 历史局部候选的技术对账

冻结入口复用作者输入的同一 ACK 事实，只检查该 run、作品、会话的完成帧。候选以本 run 的持久待采纳 ID 收窄，再核对目标章、`TENTATIVE`、`target_segments` 与 `replace_segments`。现有 `writerArtifactMatch` 逐字对账同次 writer 的标题、正文和理由。最终可见文本必须出现对应 item，输入前已有同一 item 或缺输入前采样时记缺证。

B28 历史原生档案中，候选文本在后续页面仍可见，单凭文字出现会错签后续回合，见 `artifacts/b71-audit/2026-11-11-g2-candidate-visible-baseline.jsonl`。用 B82 首批原始 ACK、终局和 AX 文本离线复验，候选判据返回 `run_not_completed`，见 `artifacts/b71-audit/2026-11-11-g2-candidate-actual-failed-run.json`。writer 新日志的字节匹配由确定性回归验证，正式实模正例仍待取证。

#### G2 页级使用与 writer 自报的技术对账

页证据附带已核对的 canonical call ID 与原生 `content.observation_ref`。候选证据给出本 run 的 writer 调用引用。专项从该次 writer 已按 Provider 双键绑定的自报中，逐页核对引用和实际请求中同一个原生 tool 结果的 call ID。仅出现在 Base 或 scope 文本的引用、另一次 writer 的自报、对应其他 call ID 的观察都不足以成立。

计划内读取也进入页级判据。每页用自己的版本、范围、正文和观察身份对账。一个计划里的两页可共用实际父调用 ID，紧邻请求须带有完整且等值的聚合结果。部分成功的聚合按各子观察状态取证。确定性反例覆盖缺版、错版、紧邻请求改写、不可用子观察和父调用绑定错误。

缺页、缺候选或缺页级使用时专项保留报告并退出。首批实模未通过。后续修订目标定位沿 [B28](B28-whole-chapter-revision.md) 实施，最终实模结果见下文 G2 冻结批次。

### G3 既有批次预算对账

对 [B71 已登记的两次回流](B71-provider-message-fidelity.md#2026-11-11-b81-交付后的完成度复核)，SQLite 中的 canonical assistant 消息均以 `provider_call_ref` 和 `provider_run_ref` 精确匹配上一条 Strata 调用；失败结果按同一 canonical call ID 紧随其后。两次 run 均正常完成，Provider 实际调用数与持久化消耗分别为 5、6，低于各自上限 33、13。独立 G3 批次仍需核验修正授权和预算触顶后的终止行为。

G3 的只读修正批次冻结在 `artifacts/model-contracts/b82/b82-g3-readonly-02-preregistration.json`。沿用 G2 的作品和同名章前提，作者按页面显示的第 2 章请求根据已保存正文开头两段作答。01 未启动，02 将回答依据与产品读取页的范围分开表达。原生驱动复用真实工作台、阅读页和一次原话提交。页面判据只看当前回复与终局、带实际范围的目标章读活动、前后已保存正文和候选控件。技术判据沿 `validation_result` 的 canonical 调用身份与 Provider 双键，核对失败只在紧邻真实请求回流、原话字节、只读授权及实际调用预算。无真实失败时如实登记缺证。预算触顶的终止分支另取证。

### 作者可见驱动的验收边界（2026-11-11）

作者明确要求，测试和验收按作者实际知道的内容与可做的操作驱动。早期普通 live 入口曾用内部作品 ID 在作品选择失败时改库并重启，并按内部运行身份等待终局。旧 G2 判据也把逐调用内部引用对账作为页面通过条件。旧批次保留作诊断。

复用现有真实工作台和外部驱动。脚本用可见作品名、章名与章序定位，通过自然原话发送，读取本次页面可见的回复、等待、失败或待采纳候选。对比前后阅读页判断已采纳正文是否变化。内部章、角色、段、版本和运行标识不参与脚本选择、输入或页面验收。Request IR、日志和持久化记录用于单独核对 B71 技术机制。相关工程规则见 [场景化验收](../../docs/engineering/scenario-acceptance.md)。

本场景保留两章同名的作品前提。目标阅读与候选都须能从页面展示的章序、章名或可见原文辨认出作者指定的章节。候选只显示相同章名、作者无法判断实际对象时记为缺证。

读完全章需要页面显示从首页到末页的连续覆盖。已归档的真实 Tauri 续读页面只在首页显示有效字数，末页显示 6001–7000 的范围。这份页面证据无法说明首页覆盖，后续用作者可见的实际已读范围补齐。候选出现后还要比对前后完整可见阅读页，页面加载中、投影过期或刷新失败时保留实际状态。

共享作品选择已改用可见菜单。B82 G2 新入口从封存的作者可见目标构造操作，提交原话后只按本次页面状态推进，按完整可见阅读页和待保存的局部候选判定。定向测试通过 38 项，其中可见批次的测试从构造起就不生成应用数据库、报文或内部编号。只用首批归档的原话及页面文本复核，仍可辨认本次「失败」终局，换成另一条作者请求则取不到终局。见 `artifacts/b71-audit/2026-11-11-b82-author-visible-archive-recheck.json`。

准备阶段已移除对种子日志中的作品、会话 ID 的依赖。在没有种子日志和数据库的情况下，测试用冻结的作品名、章名与已保存原文即可生成配置。正文首页活动现在显示实际起止位置和全章字符数，同时保留有效字数。应用定向测试覆盖首、续、末页及一次读完的短章。

原生批次 `b82-g2-visible-02` 在输入前打开了实际阅读页。目录和正文标题都显示同名「灰烬中的手印」，可读末页原文，未显示用于区分两章的章序。驱动在阅读页等满约 60 秒，未进入作者输入步骤，也未发起模型调用。原生窗口已退出，Strata 槽位已卸载。实际页面见 `artifacts/slice-verify/b71-first-consumer-live-b82-g2-visible-02/failure.jpg` 与同目录 `failure.text.txt`。

原生实模批次 `b82-g2-visible-03` 使用相同作者原话和 Strata `iq3_s`。目录和正文标题显示「第1章：灰烬中的手印」与「第2章：灰烬中的手印」。输入就绪用时 982 ms，提交用时 1547 ms，原话随后 86 ms 可见。页面终局等待 26.8 秒后显示「失败」。两条阅读活动连续覆盖 1–6000、6001–7000，已保存阅读页前后相等，最终无待保存候选，G2 仍未通过。Strata 已卸载。截图、页面文字及逐项结果见 `artifacts/slice-verify/b71-first-consumer-live-b82-g2-visible-03/`。

独立技术诊断记录到四次真实判断调用。模型第一次按同名标题查询，收到歧义结果后读完目标章。两页观察分别在紧邻的第 3、4 次请求以原调用身份进入。模型随后提议整章改写。应用保留作者的局部授权，当时的定位器把「发现的重复写法」当成具体字面目标，返回 `target_missing`，writer 没有启动。模型文字声称已做成整章候选，页面没有候选控件。逐项对照见 `artifacts/b71-audit/2026-11-11-b82-g2-visible-03-diagnostic.json`，接续处理见 [B28](B28-whole-chapter-revision.md#由观察定位的局部修订目标)。

驱动能在阅读页已加载且摘录可见、目标章标签缺失时立即截证并报出选章原因。等待状态识别同时覆盖归档页面的「等待你回复 · 创作」，不把正文中的相近措辞识别成待答。

原生实模 `b82-g2-observed-target-04` 沿用原话，实际出现「第2章：灰烬中的手印（指定段落修订稿）」待保存候选，前后阅读文本逐字一致。输入区在约 1 秒就绪，提交约 1.5 秒，页面约 47 秒到达本次结果。页面只记录 1–6000 字符，判断说明复述了内部章与草稿引用，G2 仍未通过。Strata 已卸载。批次原始证据在 `artifacts/slice-verify/b71-first-consumer-live-b82-g2-observed-target-04/`。

技术诊断记录四次判断、一次 writer。模型选中的一个 B36 段完全落在实际首页。首页以同一个原生调用身份进入后续判断及 writer，writer 返回一个候选并自报章、草稿和段，缺该次页观察的使用声明。该次判断请求的成功页有后续起点，却没有续读提示。观察追加时用追加前的探索列表计算续读阶段，导致首页成为第二次探索后，实际已可续读的状态没有投影到该页。作者说明的来源与后续处理见 [B86](B86-structured-model-materials-internal-ref-isolation.md)。独立诊断见 `artifacts/b71-audit/2026-11-11-b82-g2-observed-target-04-diagnostic.json`。

单次探索的续读提示已改用与运行状态相同的追加后列表。全章回环在下一次实际 Request IR 中复现空提示，修复后观察携带未读范围和续读方式，长章预算回归同时通过。

原生实模 `b82-g2-continuation-05` 复用原话与页面入口。**作者页面通过**。本次可见两页分别读到 1–6000、6001–7000 字符，目标章局部候选待保存，前后阅读页逐字相等，当前回合未检出内部标识。页面结果用时约 58 秒，Strata 已卸载。结果、截图和 AX 见 `artifacts/slice-verify/b71-first-consumer-live-b82-g2-continuation-05/`。

首页的续读提示进入第 4 次实际模型请求，明确给出未读范围和当前只允许同章续读的状态。两个正文页的原生结果各自进入紧邻请求，也等值进入第 6 次 writer 请求。模型从实际观察选中四段，writer 返回四个替换条目。它的自报使用了章、稿、段引用，未声明具体两页的观察身份。**G2 技术使用证据仍待补齐**。本次页面零检出不消除上一批从判断 `reason` 进入作者面的泄漏路径。逐项技术证据见 `artifacts/b71-audit/2026-11-11-b82-g2-continuation-05-diagnostic.json`。

同批只读对账确认，两页原文与同一已保存稿的实际版本和字节范围一致。页面对应一个待保存候选，其四项标题、正文和理由与原生 writer 响应逐字相等。见 `artifacts/b71-audit/2026-11-11-b82-g2-continuation-05-pending-source-proof.json`。

#### G2 冻结批次通过（2026-11-11）

writer 的既有 `submit_tentative_artifact.self_report.used_context_refs` 在原生 schema 中明确为可选字符串数组，说明区分实际使用的底座来源与成功工具结果的观察身份。该字段属于模型自报。作者仍用章名、页面章序、原文和可见控件操作。

`b82-g2-writer-refs-06` 沿用原作者输入。真实 Tauri 记录两页连续覆盖 1–7000，显示同章的一项待保存局部候选，前后阅读页逐字一致，本回合可见文本未检出内部标识。页面结果约 56 秒到达，Strata 已卸载。见 `artifacts/slice-verify/b71-first-consumer-live-b82-g2-writer-refs-06/summary.json`。

事后运行 `node scripts/native_b71_evidence.mjs audit-g2 <batch-dir>`。06 的五次原生调用对账、两页版本/正文/紧邻请求、当前候选和 writer 响应逐字对账、逐调用引用边界及两页的实际 writer 自报全部通过。05 仍按同一判据因五项引用越界和缺少页级声明失败。技术命令只读取归档，原生页面判据独立完成。报告分别见 `artifacts/b71-audit/2026-11-11-b82-g2-writer-refs-06-mechanism.json` 与 `artifacts/b71-audit/2026-11-11-b82-g2-continuation-05-mechanism.json`。

G3 和 G5 的后续场景继续按同一边界迁移。现有普通 live 和行为覆盖驱动以 ACK、报文或运行记录等待终局，确认/拒绝驱动也使用报文推进下一步。由这些路径得到的历史批次可用于技术对账。正式补证须先根据当次可见反馈完成作者操作与页面判定。

完成清单现在对显式摘要和同切片的最新摘要使用同一原生判据。检查实际驱动、切片与通过状态，现代原生摘要还与同批完成标记核对。以真实归档复测，06 原生通过摘要可用，04 失败摘要、来源未证明的旧摘要、错切片和错完成标记均拒绝。技术用材仍由独立的 `audit-g2` 判据核验。

## 变更记录

- 2026-11-08：立项（承接 B71 后续候选；G6 明确移交 B81 CP5）。
- 2026-11-11：按 VS-00L §7 更正 G3 范围，复用 B81 实模报文对账，并登记各批次预注册准备。

### 2026-12-04 R08 三 wire 证据责任确认

作者接受 [R08 最终工程与业务差额的限域裁决](B87-model-interaction-request-projection/R08.md)：Chat Completions 的真实模型/Tauri 证据与三 wire 的真实 Gateway 投影、受控接收/拒收/回流证据组合，足以签收 R08 系统机制；未将 Responses/Anthropic 的真实模型覆盖签 PASS。当前同源工程专项 508/508、原生证据判据 498/498，Chat 主链 44/44、独立摘要 1/1；原件 `artifacts/slice-verify/r08-u4-final-audit-8230ecc6-01/`。Responses/Anthropic 的官方模型请求、原生工具/响应、流式终止、usage 与实际页面闭环继续由本任务既有 provider 实模矩阵承接，官方凭证/合法授权具备才冻结执行。原 G2/G3/G5 义务不减，未获得凭证不造 PASS、不冒充 Chat 转译等同官方模型。B87/R19 的三 wire 工程回归与全局报告保留该缺证；不要求 R18 为独立 provider 环境暂停。

### 2026-12-06 独立 G3 旧判定器退役

按代码必要性收敛裁决，移除无现役调用者的 `authoring_g3_evidence.mjs`（519 行）及其索引，不留兼容入口。G3 对失败校验、真实后继请求、原 call ID、原因及权限的业务义务不取消，沿现有修订旅程和实际回执/请求证据核定；未完成项仍按 B82 原责任记录，不以源码退役代签实模证据。

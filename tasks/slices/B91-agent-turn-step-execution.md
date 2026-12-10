# B91 · 统一 Agent 执行语义与运行生命周期闭环

**状态**：**done（2026-12-10，现役统一 Agent 执行与生命周期范围结案）**。作者确认从大型执行架构研发改为现有能力核验及必要缺口收口；以[现役任务核定](#现役任务核定2026-12-10作者确认)及[现役结案](#现役结案2026-12-10)为准。当前生产代码已承载核心义务，真实桌面连接故障/恢复及多页阅读补证完成，本轮无新增生产代码。原 CP0–CP3、预算、计划、durable 执行等记录及原验收证据保留为历史，不是追加实现或复验清单。[B87 签收范围](B87-model-interaction-request-projection.md#3-r19-当前关闭条件与签收边界) · [执行顺序](../NEXT.md)
## 现役任务核定（2026-12-10，作者确认）

**产品目标不变，工程方案重核。** 作者一次真实目标可以在合法范围内持续判断、调用工具并交付，直至模型结束、实际需要作者决定、取消或真实失败/资源边界；不因内部固定次数要求作者反复输入「继续」。作者知道真实已交付、未完成与停止原因，能够控制运行；历史与后继模型知道事实而非猜测。小说语义的判断属于模型及作者，应用仅提供可信能力、事实、授权和资源边界。依据 [ADR-0037](../../docs/design/adr/ADR-0037-codebase-necessity-convergence-and-unified-agent.md)、[VS-00L §20.8.8](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#2088-目标驱动执行真实终态与资源边界2026-12-09作者确认b91-待实施) 及 00 §2.3–2.4，当前没有独立的 N 轮/N 步框架建设义务。

**结构核定基线：** Mac 主工作树 develop/dialogue-based-novel-workbench，HEAD a52f7274，干净。现 AuthoringAgent 是唯一会话运行 owner，Provider Execution 为真实推理/传输，AgentTools 为原生工具，SessionHistory/AuthoringSessionLog/Interaction 为同源事实，AdoptionRepository 为正式采纳权威；WorkspaceChannel 与真实 Tauri 工作台消费已提交事实及实际 owner。生产路径无旧 AgentRunBudget、AgentRunServer、ExecutionOrchestrator、DialoguePlanningService、NativeToolExchange、JudgmentProtocol 或 max_steps/remaining_steps 引用。历史 CP 中统一多层预算、旧 Plan/Step/Goal 状态、durable 自动续跑、独立 Why/Replay 等已因 ADR-0037 失去现役实现基础，不恢复；真实容量、超时、传输安全、权限、已交付不重放、作者原话、候选、事务及取消等有效义务保持。运行正常结束不是文学目标达成。

| 现役判据（不以历史实现或测试数自证） | 已有证据及当前核查 | 剩余动作 |
|---|---|---|
| G1 一次作者目标不受任意固定步数限制；真实反馈可继续、可纠正失败、不同输入不因相同错误码拦截；真实无进展如实终止 | 12-09 阶段1–4应用集成，真实同 Run 11 次调用、10 份章节候选；B93 当前结构实际 18 次调用；当前 AuthoringAgent.start_execution/continue_run、AgentTools.repeat_feedback 及直接产品用例仍在。 | 核后续治理对该真实主链的影响，复用适格证据；不重跑已经证明的长章任务。 |
| G2 真实结果、退出原因及作者可见/后继模型供给一致；正常结束不等于目标全部完成 | persist_transition 同事务写段头、Interaction/TurnResult 与 run_transition_committed；正常模型回复文案是「本轮模型回复已结束」，输出截断另记失败。 | 只核当前版本新产生的运行事实；历史不适格会话不形成修复或兼容义务。 |
| G3 候选独立交付及唯一正式采纳；等待仅依真实裁决，多个问题与部分回答、steer、取消、迟到响应、重复提交有明确实际归属 | 12-09 阶段2–4及阶段5；12-08 S4/R19 实际采纳/舍弃/停止/补充；B93 12-10 真实多问题等待及当前作者控制。当前工具交换先持久化再广播，Provider Task 实际 DOWN 后才续行。 | 核现役调用与必要反例；B46/Q3C/Q1C/B47 保持各自独立责任。 |
| G4 会话离开/返回、连接变化与资源释放，失去 bounded owner 时不得伪装活跃或自动重跑；已提交事实仍可查 | 12-09 真实离开期间完成/回到会话、连接失败及恢复；最新 B93 资源收口。当前 channel 按实际 Registry owner/snapshot 订阅，无 owner 不恢复旧运行。 | 核当前正常退出、当前运行的真实异常边界；不为历史数据增加失活结算、跨进程执行恢复或持久调度。 |
| G5 当前原生桌面可见事实/阅读位置 | 连接健康刷新已在 cc893462，分页锚点已在 8ce912b0，当前代码仍有真实健康查询和 viewport-relative anchor；旧 B91 artifacts 存在截图，单张截图不能证明分页位置稳定。历史真实 HTTP 128 条精确顺序及跨会话游标证据仍有效。 | 只补实际健康显示/多页阅读的真实桌面必要证据，不新建浏览器或专属验收框架。 |

**现役开工七问。** Contract：VS-00L §20.8.7–8 和 ADR-0037；Invariant：唯一 live owner、真实终态/裁决/历史同源、不得复活或重做，候选不越权；Boundary：现 application owner/SessionHistory、persistence 事务及 web/frontend 消费，仅实际缺口才改，domain/agent/common 不因旧 CP 扩张；Consumer：真实 Tauri 工作台与后继实际 Provider 请求；Proof：既有实际请求/原始桌面和当前直接业务测试的同源核对，新增必要反例独立判据；Acceptance Driver：实际 Tauri 外部系统操作，不给生产代码增加验收感知；Exploration：不新增作品要素，沿现实际观察及资格机制，不改变最小供给。

**历史会话观察与作者裁决（2026-12-10）。** 只读观察到 B93 历史合成会话 run_mxh38dls_3 的段头仍为 awaiting_author，两个问题仍 open，原 owner 已不存在。该记录仅证明历史存量状态，不证明最新版本新运行违反产品契约。作者明确：不因历史旧会话数据不符合最新版本架构而兼容。撤回此前基于这一记录提出的读取时旧 Run 结算方案，不新增历史扫描、修复、迁移、转换、补写终态、兼容解析或专属测试；不修改原数据库或原始验收证据。历史会话的退出与真实作者数据保护依 AGENTS.md 既有规则，另按明确授权处置。

**当前生命周期核定边界。** 运行历史只证明当时已提交的事实，实际 Registry owner 才是当前运行控制权威。当前代码在 channel 读取不到 owner 时返回空实时快照，工作台按 live run 过滤问题操作，旧命令不能启动新 Run。仅在当前版本正常操作或真实故障产生的新会话中发现可观察的不一致、错误供给或资源泄露，才根据现役职责决定最小修复；不以历史旧数据或人为构造不可能状态作为实施依据，不预设需要持久化结算。保留当前退出、取消、任务实际停止、错误原因、已交付事实等独立有效义务，不把历史状态兼容混同于当前资源生命周期可靠性。

### 当前新会话等待恢复核查（2026-12-10）

**todo（P1 当前实证牵引，历史结案范围不改）**。不同于上节历史数据观察，此次《雾渡》是在当前代码正常操作产生的新 Run `run_mxhpv10h_3`，已真实等待六题后正常关闭实际 Tauri/BEAM。HEAD `102096ff` 重开同书：15份候选恢复、问题交互不再显示、主输入框为发送；原段头仍 awaiting_author，原 owner 已停止。实际普通作者自然答复经发送形成不同 Run `run_mxhq9vw5_3` 并 completed，旧段头未变化。现明确 owner 消失不伪装活跃、不自动重跑的边界仍有效，不推定必须恢复旧 Run 或补写终态；待核原等待的作者可观察历史、退出/可继续原因和后继实际供给是否符合现役 VS-00L/ADR-0037，不把当前真实案例当历史兼容，不新增全局扫描/迁移/双 owner。若确认需处理，独立定义实际退出与后继继续的预期和反例、复用现 runtime/session owner。P1 可沿真实新 Run 继续，不以本条登记判定恢复通过。证据、资源收尾及原输入见 [P1](VS00D-G-GAP-RECONCILIATION.md#当前架构连续创作)。

**执行顺序与结案条件：** 现役任务核定 → 核当前正常生产主链和已有直接证据 → 仅补实际必要的当前版本缺陷及真实桌面证据 → 核账结案。G1–G5 需有现役适格证据或明确已移交的独立责任，不以旧 CP 数量、代码量或测试数代签；整体文学质量/篇幅归 B92/P1，材料语义与来源归现 B42/B27，长期历史有界归 B95，作者委托归 B89，不扩大 B91。无建库/worktree 授权时不得创建；需要隔离 DB 的实际集成不能以静态检查代签。
**本轮现状证据：** 前端 typecheck/lint、13 文件 89/89 已实跑通过（a52f7274，既有 PATH 补齐后，首次 pnpm 未找到不算失败产品用例）；前一轮实际启动现 dev 后端/Tauri 构建，作者要求先核定后停止，未完成桌面操作、未发模型请求。已回收自有 launcher79730/backend79739/desktop79773 进程组和临时配置，4657/5768释放、原 Splash89914/8000保留、常驻库无 WAL/SHM，唯一主工作树，无新 DB/worktree。后续验证以当前修改和实际运行证据为准。

**现役独立复核 checkpoint（2026-12-10，Mac HEAD `fb8426aa`，未结案）。** 基于现项目画像、AGENTS、ADR-0037 §5、VS-00L §20.8.7–8 及当前代码，结论仍为产品义务有效、旧架构建设无必要。`git diff --name-only a52f7274 HEAD` 仅涉及 VS-00L、NEXT 与本任务文档，当前生产代码与前一轮前端检查基线一致。现生产路径无旧 AgentRunBudget/AgentRunServer/ExecutionOrchestrator/DialoguePlanningService/NativeToolExchange/JudgmentProtocol/max_steps/remaining_steps 引用。沿 `AuthoringAgent.handle_info/continue_run/start_execution` 核实际 Task DOWN 后续行、取消/steer、等待时限与终态；`AgentTools.repeat_feedback` 为实际反馈判定，`persist_transition`/SessionHistory 为现终态事实，`WorkspaceChannel.attach_runtime` 与真实 Registry owner 为实时边界。现直接产品测试仍有超过20步、真实不进展、部分答复/等待、迟到结果、steer、实际执行进程退出与重连等判据；本轮只核源码与测试存在性，未新运行需建库的后端测试。无证据支持为旧会话增加结算/迁移或再建执行框架。

- **原始证据核对：** 实际读取 `artifacts/slice-verify/b91-stage5-20261209/dev-continuation-canonical.json`（7 Run、85 canonical、36 Interaction、3 正式章；6 completed/model_response、1 failed/connection_refused；11步长任务对应 Run `run_mxf1v9lz_1o8` 26 canonical），另核物理请求原件18条（文件每行有原日志前缀，剥前缀后可解析JSON）及34条事件；三文件 SHA256 与本卡 §13 历史登记一致。这证明当时实际运行与终止事实，不把正常停止冒充文学目标完成，也不代签当前版本尚缺的桌面义务。G1–G4 以现结构与适格证据继续核账，仅对实际回归实施修复。
- **G5 核定及待验证：** `useWorkspaceConnection` 对真实 snapshot/非 live 终态触发 `refreshProviderHealth`，`providerHealthQuery` 取实际服务健康，`ConversationTimeline` 保存可见 interaction 的 viewport-relative offset、区分主动导航与数据刷新；均已有现役消费者，不需要新状态体系或浏览器 driver。只读查常驻库：可候选历史样本 `48f02493-5a24-4ff2-b817-eaf5dec9aeff` 有41条可见消息、9段均有终态原因且无非终态段（需先确认属于适格可操作样本，不假定格式相同即语义兼容）；原128条会话存在非终态旧段，不作为当前生命周期验收或兼容依据。B93 的 fed803aa 会话旧等待段沿已定处置，不新增清扫。桌面辅助功能 frontmost 探测实际10秒超时，未启动本轮 Tauri、未操作作者窗口、未触发模型、未获新原生证据；下次从当前版本可控真实桌面核连接状态/恢复、连续加载更早消息时可见锚点保持、返回最新。缺证保持 open，不以旧截图、静态代码或HTTP分页代签。
- **资源与工作区：** 仅主工作树；未新建数据库或写入作者库（immutable只读查询），无 WAL/SHM；4657/5768 无监听，未发现本轮遗留 osascript/后端/Tauri 进程，原 Splash 保留。已有 NEXT、本任务表格格式 WIP 先保留；本次仅追加核定 checkpoint，不覆盖既有修改，不新增生产实体或代码，不代签 done。

**G5 实际原生验收 checkpoint（2026-12-10，HEAD `fb8426aa`，部分通过）。** 本轮 Mac Runner 原生辅助功能 trusted=true，现 `scripts/dev.sh` 在唯一既有 dev 库、临时独立桌面 profile `b91-g5-20261210` 启动实际 Phoenix 4657 与 Tauri 1280×801 窗口，Vite 5768 为原生 WebView 开发来源而非独立浏览器验收。实际 Strata 未监听 47831；产品 `/api/provider/health` 返回 `connected:false, detail:connection_refused, provider_display_name:本地模型`，当前原生 AXButton 和窗口截图一致显示「本地模型 · 未连接」；窗口截图 SHA256 `cb305065c7175a3699a2a9ea84ac02d96c097869d5e7914e7e8c2780ccb44229`（本次会话内原件，导入仓库未获可信 host-file provenance，不声称仓库有副本）。启动状态/连接失败显示通过；未发送作者消息或推理请求，尚未验证本次 Run 终态触发刷新或恢复显示。已核 `48f02493-5a24-4ff2-b817-eaf5dec9aeff` 属既有 B94 合成验收作品「B94 验收：天龙长章」，41条可见消息、9段有终态原因且无非终态段，可优先用于现役分页操作，不操作真实《天龙八部神游记》；连续两次以上翻页须另核适格足量样本，不为满足数量强行兼容旧会话或造历史。

- **实际阻塞：** 屏幕观察发现 macOS UserNotificationCenter 询问是否允许 `webcodex-runner` 查找本地网络中的设备；该系统授权弹窗挡住工作台，AX press 作品选择未导致菜单打开，故没有实际切换/翻页。未代作者授权或绕过系统权限，健康恢复、连续分页及阅读位置前后对照保持未闭环。下一次先由作者本人处理系统弹窗，重新核对窗口及可用样本，再从当前原生入口完成缺证；不扩大为产品修复。
- **独立工程验证与收尾：** 当前源码前端 `pnpm typecheck && pnpm lint && pnpm test -- --run` 实跑 13/13 文件、89/89 测试通过；仅直接产品机制证据。原启动 Job `wc_job_lkooSwaqakhuOD2s` 300秒 timeout 后 launcher 已退出但本轮所属后台进程组84180/84215 仍活着，实际辨认归属后定向 TERM 回收；4657/5768 已释放，原 Splash89914/8000 保留，独占空 profile 与临时 Tauri override 删除，常驻库 WAL/SHM 自然回收，无新 DB/worktree。此为远程启动工具超时清理事实，不将其冒充新产品 Agent 生命周期缺陷；本轮未修改生产代码。B91 保持 doing，等待 G5 原生证据。

## 现役结案（2026-12-10）

**现役范围 G1–G5 结案，基线 `fb8426aa`。** 前述独立源码复核、12-09 真实多步执行/候选/控制及 12-10 B93 实际证据与本轮原生补证共同支持现役任务。G1 真实长任务无固定步数退出、真实反馈/无进展判据仍在；G2 同源终态、真实原因与作者展示核对通过；G3 既有候选交付、实际裁决、等待/补充/取消边界沿当前单 owner 与事务承接；G4 已有真实离开返回、运行控制和实际失败证据，当前新 Run 按真实终态收束且未复活；G5 如下实际补证通过。不将既有证据描述为本轮新跑，不增加历史兼容或重复模型任务。此前前端 typecheck/lint、13 文件 89/89 已按同一生产代码实际通过，本轮未创建测试库重跑后端集成。

- **当前真实连接/终态刷新：** 权限由作者解除后，在 Mac Tauri 1280×801、Phoenix 4657 与既有 Splash 8000 环境中复用 B94 合成验收作品 `a13bf30c-6c13-438e-acf6-8cc1b0d3a19f` 的现役会话 `48f02493-5a24-4ff2-b817-eaf5dec9aeff`。以本次独占后端的现有 runtime provider 配置入口切换到未监听的 Strata 47831，未改变共享模型服务、作者长期配置或生产代码。原生提交短输入，`run_mxhede9f_7` 实际 `failed/connection_refused`、6 条 canonical，最后 scope_update 记录实际 run_transition，Interaction 原文「无法连接模型服务，请确认模型服务可用后继续。」，桌面顶栏由连接状态自动刷新为「本地模型 · 未连接」（原生截图 SHA256 `492af0c53e5965c3d2fda90064912185d2ca493a4b66c3acde49ffe0766b6ee7`）。切回实际健康 Splash 后，原生再提交短输入，新 `run_mxheei3l_j` 实际 `completed/model_response`、provider_completion=complete、provider_reason=stop、5 条 canonical，模型原文「连接已恢复」，`pcall_mxheei44_l` 对应真实模型消息；旧失败仍为失败，不重跑不补写；两条 Interaction 的 adoption_state.pending/resolved 均空。实际 UI 顶栏恢复「本地模型」，健康接口 connected=true，截图 SHA256 `78160e5b6b0c6e04bd8e50fd05a60f96f793b22cc3b710ba09722ed4e8c12335`。这证明当前终态及健康刷新，不把正常模型停止当作开放式创作目标达成。
- **当前真实阅读位置：** 现役 B94 会话原有 41 条可见消息，原生操作「加载更早消息」成功；加载前后窗口原件 SHA256 `9fa2db4c7172b45e014d7525943a77e4aaba0a82dcfb931b64022cc1c21139cb` / `e27a1db3ac34ca5bf15f9d25adbc1713df4b45ac8e3558ff9fc28c88c7bd61f7`，可见内容保持在原阅读区域，后续主动发送新输入到最新结果。再切至同一合成作品既有只读历史会话 `c67f8a2e-2521-4fa0-99a6-1e862dd0eaaa`（128 条 user/assistant Interaction，输入实际 disabled），仅使用合法可显示的历史 Interaction 验证分页阅读，不读取旧 Run 状态来判定当前生命周期，不转换旧数据。原生三次「加载更早消息」对应 18:15:43、18:16:31、18:17:51 的真实 HTTP before_id 分别为 `a974431b-7fab-444a-88c6-5870e9692a90`、`c273071f-6b03-4164-93cc-46f756f5438f`、`d415296b-d754-4dd4-a84c-7386a4f231c8`，均 200。三组前后原生截图 SHA256 依次为 `d3b12f1d3ebbbbe046dba55470f69dcf7062f37e747d0588d5dd0727bd53bf4b` / `6a6bacd9268c9a5150e795332ba69bfcadc92fdff008630a16008c2122ac93e0`、`254dcce2e5465cc4f29b22bd2688ae5ffbbc3af1977761936ded061c1314ec14` / `6eff1c88a6a58edb4bede9c8c62cf219c510f0f4255f3cf2b49d0d815349b3b1`、`f0663133ead8550b96a2c219a2ec29703e46d26d982364525e8706e0245a3ae3` / `073d48927b8b1aebd6e7e80f967b1a4ef6c80ba716fdf38f0024974a36a10245`。每次通过原生滚动到分页入口再触发加载，观察前后阅读内容没有被拉回最新；不声称像素级测量或本轮完整加载全部128条，完整顺序/跨会话隔离仍引用此前真实 HTTP 证据。未新增独立搜索跳转/压缩/浏览器矩阵；截图原件在实际 WebCodex 会话，受 host-file provenance 限制未持久化仓库副本，保留标识而不伪造文件。历史会话计数仍128，现役会话因两次短验收增至45，新 Run 总数2（常驻库段数126→128），未采纳候选或修改真实作者作品。
- **最终资源及结案边界：** 启动 Job `wc_job_U1YKHaGCfXwIohgE` 达1200秒外部上限后 launcher 退出、其独占进程组86783/86817遗留，核清归属后定向 TERM；实际验收已完成的两 Run 终态不受此影响。已确认所属进程组消失、4657/5768 释放、独占空 outbox/profile 与临时 Tauri override 删除，常驻库 WAL/SHM 自然回收，原 Splash89914/8000 保留、唯一主工作树，无新 DB/worktree。任务结束前核账未发现当前产品缺陷；无生产代码改动。外部远程工具进程管理超时非产品 Run 缺陷，已实际收口。现役 B91 不再扩大；未被 B91 代签的独立责任仍在 Q3C（原文字节）、B46（裁决重传/冲突回执）、Q1C/B47（正式写入版本边界）、B95（长历史合法退出）、B89（委托）、B42/B27（材料/模型语义）、B92/P1/I10（创作品质）及 B87 R19 既定剩余范围。NEXT 按原排序补位 Q3C，只切任务选择，不在本轮开工其实现。

以下 §1–§13 等保留原任务形成过程、历史设计、真实证据及引用锚点；其中被上述现役核定和 ADR-0037 覆盖的旧机制、CP 及验收矩阵不再是实施清单。

## 1. 来源与作者效果

2026-12-09 作者确认[目标驱动执行与固定步数退出](#目标驱动执行与固定步数退出2026-12-09作者裁决)，以 [VS-00L §20.8.8](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#2088-目标驱动执行真实终态与资源边界2026-12-09作者确认b91-待实施) 为当前设计依据。先取消固定步数限制、核真实终态及后续模型事实供给，再推进 12 月 8 日已定的[作者交互与执行生命周期](#作者交互与执行生命周期前向核定2026-12-08独立后续义务)：候选及时交付、必要等待、多问题及裁决后继续/结束、真实无进展处理、原生验收。恢复/控制、重复或异内容输入、过期回复及迟到结果保持原义务，S4 独立缺证保留。下文旧预算与已退役实现记录仅作历史；与本次裁决冲突的普通任务固定 grant/步数扩容规则不再作为实施要求。

承接 [B43 的执行约束](B43-gate-order-residual.md#作者主权与动作回执)。讨论和只读求证可以继续。实际执行前须核当时的作者授权、目标及剩余预算，缺少决定时向作者说明缘由和可行下一步。补充要求、重连或重新规划后保留已提交效果，同一指令至多执行一次，过期答复不能接管另一项工作。重开后仍能区分已完成、受阻和未执行。

作者于 2026-11-25 要求独立处理“两次就耗尽”的限制，并提出应用应具备“n 轮、每轮 n 步”的概念，参考 DSH。本任务采用其轮、模型交互步、传输尝试分层的思想，重构项目已有运行链。

作者给出目标后，Agent 能在有效授权与任务资源内持续完成“判断 → 取材/调用能力 → 接收结果 → 再判断”，可修正的失败有继续机会；目标完成、需要作者、取消、真实不可恢复故障或资源边界才按事实停止。后续输入和运行中补充有清晰归属，作者无需因内部低次数上限反复发送“继续”。

“n 轮、n 步”描述可变长度的执行结构，不是要求每个任务跑满固定次数，也不等于无限运行。简单问题可一步结束，取消/拒绝可在尚无模型步骤时结束。模型正常停止、一轮结束、计划耗尽与作者目标达成分别记录，不能互相冒充。

愿景依据：[00 §2.3](../../docs/design/00-vision-and-engineering-roadmap.md#23-产品形态判断驱动的创作伙伴2026-07-15-用户拍板收敛)。运行与历史契约继续由既有 UA-01、[VS-00L](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md)、[ADR-0035](../../docs/design/adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md) 持有；本任务不另建 Agent 框架。

## 2. 术语与映射：先分清，再改实体

| 概念 | 本任务采用的语义 | 既有映射与约束 |
|---|---|---|
| Session / 会话 | 连续多轮工作的历史与上下文容器 | 复用 `AuthoringSessionHistory`、session canonical 与现 persistence；不另存第二份对话 |
| 作者输入轮 | 真实作者消息或绑定作者动作及其来源 | 复用 `TurnInteractionService`；内部纠错不能伪造新的作者输入 |
| 运行轮（DSH Turn 参考） | 从实际输入或合法续轮触发，到本轮明确停止的一段模型循环 | 与本项目作者 Turn、`AgentRun` 的精确映射由 CP0 核定；不假定三者一一对应，不预建 Round/TurnRun 表 |
| 模型交互步（DSH Step 参考） | 一次逻辑模型推理及该次响应要求的工具调用/结果；没有工具的最终回答也算一步 | 从既有 canonical、ProviderCall、ToolCall/Observation 关联事实派生；不直接复用作者可见 PlanStep 名义 |
| 计划步骤 / 运行执行步骤 | 分别是作者可见计划单位、经过执行门的实际动作单位 | `AgentPlan.PlanStep` 与 `AgentStep` 已明确不同；一次计划推进或执行步骤可能包含多次模型交互 |
| Attempt / 传输尝试 | 同一个逻辑模型请求的网络发送、重连或重发 | 单独记录实际调用与消耗，不因此新建运行轮或推进计划 cursor；需修正内容的下一次模型判断则是新逻辑步 |
| ToolCall / 工具调用 | 模型提出的具名调用及真实结果 | 每条调用保留真实 call_id、输入、反馈、是否派发及实际效果；同一步可有一批调用，不因数量推断并发或授权 |

`AgentRun` 当前明确不是作者 turn，也不自行授予工具权限；`AgentPlan` 明确 PlanStep 不是 runtime AgentStep 或 ToolCall。因此以上是待在原契约固化的语义与映射，不授权新建同义实体或改坏现有身份。CP0 必须给出序号、归属、计数和事件映射表；确有字段缺口时才说明现有字段不能承担的原因及真实消费者。

### 2.1 输入、续轮与目标

- 后续独立输入与运行中 steer 分开；复用现 `receive_input`、`record_steer`、goal.version 与 interrupt_state。运行中补充何时生效、旧目标后续动作何时失效，要由持久化后的同一事实决定。
- 同一授权目标未完成时，复用现有继续/重规划机制判断下一动作；需要进入后续运行轮时保留原目标、累计资源和触发来源，不能重新开 run 清零绕预算，也不能伪装作者新发了消息。
- DSH 的自动 Goal Round 是额外的续轮策略，不等于普通 Turn 内的工具循环。本项目先核已有 goal、使命、计划和继续入口，只处理当前会话中已有有效授权目标的继续，不引入平行 Goal 对象、外部事件入口或新工作队列。是否需要独立续轮计数及其 owner 在 CP0 明确。
- B91 负责当次作者目标内的持续执行、控制与资源。额外委托和自动采纳归 [B89](B89-author-controlled-execution.md)，逐章批量归 [B52](B52-longrun-batch-draft.md)，独立复核归 [B50](B50-multi-agent-current-boundary.md)。B77 的跨设备常驻研究另行判断。

## 3. 当前缺口与存在性审计

登记基线：`develop/dialogue-based-novel-workbench`，HEAD `6598b151bf33bd6b81c8faf3db52c540c969c141`。当前已有会话、运行、计划、步骤、预算、取消、steer、暂停和 durable checkpoint；需要统一其职责与政策。

| 当前事实 / 职责 | 现 owner | 处理方向 |
|---|---|---|
| 专业交换 `@max_provider_calls 2`，配置也被 `min(2, value)` 截断 | `apps/novel_agent/lib/novel_agent/provider/native_tool_exchange.ex` | 取消未经任务依据的一律两次硬顶；保留真实反馈、唯一纠错决定和准确计数 |
| 应用再次将剩余预算压到 0..2 | `apps/novel_application/lib/novel_application/authoring_operation.ex` | 传递同一有效预算，不私自叠加第二套额度 |
| 写作步骤固定估为 2 次 Provider；还有 steps/tools/provider/replans 总预算 | `apps/novel_application/lib/novel_application/agent_run_budget.ex` | 分离成本估算、资源上限与实际消耗，不把估算值当必然结束条件 |
| 判断纠错固定两次 | 现 `JudgmentProtocol` | 同批核其逻辑步/尝试归属，避免 Writer 放开而判断仍早停 |
| 普通探索固定 2 轮，准确分页另有 8 轮 | `ExplorationPolicy`、`ExplorationService` | 核读取资格与消耗控制；资格约束保留，次数策略服从任务依据，不因改步数放宽未读/跨作品访问 |
| 判断 → 观察 → 再判断已存在 | `DialoguePlanningService`、`AgentRunServer`、现 judgment/plan flow | 在原 owner 收敛继续/结束责任，不外包一层新 while/retry |
| 专业接收链已有 schema＋引用资格联合反馈，schema 仍可遮住同响应说明错误 | `CreativeProvider.Real`、现校验器、`CreativeProviderResult.errors` | 完整回流可独立确认的错误；坏形状不猜事实，不新增词表、隐藏模型复审或平行 Gate |
| 预算预检、取消、暂停/继续、幂等和 durable 恢复已有消费者 | `ExecutionOrchestrator`、`AgentRunService/Server`、`AgentRunPersistence` | 复用同一状态/事务链；bounded 不冒充 durable，恢复不重做已完成效果 |

历史两次策略来自一次格式纠错及 B71 避免“内两次×外两次”的统一预算要求；相关记录未提供两次足够或最优的量化依据。保持唯一计数与准确回执，不继续把历史数字当作产品目标。现 [VS-00L §16.7](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md#167-修订结果校验同一交换预算与作者动作边界) 明定两次，实施前须修订这一责任层契约及其消费者；本次登记没有悄悄改变 Frozen 契约。

## 4. 继续、停止与预算原则

1. 可纠正的结构/参数/材料错误作为真实反馈进入同一 canonical；模型基于反馈继续下一逻辑步。未知/损坏容器只报告已确定的问题；不能通过修改模型原文制造合法输出。
2. 每次真实调用都入账；协议纠错、应用范围校验、专业角色和可选传输恢复不能各自重置计数或相乘重试。逻辑步、工具派发、网络尝试和实际写入分别可核对。
3. 真实资源约束以实际必要性和现有唯一 owner 为准。2026-12-09 作者确认普通任务无默认固定步数或步数硬帽；实际计量保留，不作任务完成条件。复用实际容量、超时、取消和安全重试；新增资源策略须先证明真实需求，不恢复旧预算审批或将 8 换成其他任意数字。
4. 目标有证据达成时结束；需要作者消歧或新授权时等待；用户取消、确定性程序故障、资源耗尽时停止并保留准确原因。普通可修复工具失败不能无差别地变成整个目标失败。
5. 重复失败的停止判断必须结合相同输入、真实结果与是否有新信息；相同错误码但参数正在改正不等于无进展。使用现有历史与预算，不为判断进展另起一层付费模型或关键词路由器。
6. 网络结果不确定时先核真实副作用；已有结果不重复执行，未确认结果不冒充成功。恢复、续轮、重规划和新 run 均不得继承已失效授权或把旧消耗清零。
7. 一步多工具只在当前调用契约确实允许时使用；保留顺序、依赖、逐调用 Gate 与副作用边界。不借 DSH 的能力放开现单工具专业输出协议或引入并行执行框架。

## 5. 开工七问

| 项 | 本任务的约束 |
|---|---|
| Contract | 原 UA-01、VS-00L、ADR-0035、AgentRun/Plan/Step、RequestIR/ToolResult；先核术语、事件、预算和 Frozen 变更，后实现 |
| Invariant | 原始作者/模型消息与调用身份不重写；真实消耗不漏计；已完成效果不重做；目标/版本/权限/采纳保持 |
| Boundary | application 编排/预算，agent 交换/Provider，common 纯契约，domain 纯规则，现 persistence 事务恢复及 web/frontend 状态消费 |
| Consumer | WorkspaceChat 真实作者请求、补充、继续/取消，经现 Channel/AgentRun 到判断/工具/候选；无新演示入口 |
| Proof | 将模型逻辑步、计划推进、网络尝试、工具派发和实际写入分别核账；机制故障序列与真实模型多步行为分开证明 |
| Acceptance Driver | 复用现外部 Tauri/AX 及共享候选/运行/恢复驱动，覆盖超过两步、持续纠错、steer、取消、预算、恢复；产品验收感知为 no |
| Exploration | 复用真实 Base/Observation/used_context_refs 和读取资格；增加步数不把 partial 或未读材料变成 complete |

## 6. Checkpoint

| CP | 工作 | 结束条件 |
|---|---|---|
| CP0 语义与政策 | 在原设计明确轮/步/尝试/计划/执行/目标对应关系，核所有局部限制、续轮权威和默认预算依据；列全现消费者 | 无同义实体、双计数或循环依赖；设计变更与产品效果一致，可按现 owner 实施 |
| CP1 反馈与执行循环 | 统一判断、探索、专业工具和普通执行的反馈/继续/终止责任，修正硬截断与成本分配 | 第三次及后续合法纠错可发生；失败历史、调用和资源实际可核；无嵌套重试绕限 |
| CP2 生命周期 | 迁移受本次循环/预算改动影响的既有作者后续输入/steer、取消、等待、继续、重规划和适用 durable 恢复消费者；同步必要现 UI/Why，不重开无关历史恢复或多 Agent 债务 | 新目标生效、预算不重置、取消触达真实执行、恢复不重复效果，bounded 边界诚实 |
| CP3 真实闭环 | 固定多轮多步、错误纠正与异常场景，经外部真实 Tauri 和真实模型取证，跑适用完整工程门 | 完整 DoD 成立、消费者同批迁移、无无效兼容入口、可审查提交与证据完整 |

各 CP 降低执行规模，不缩小本 slice 的完整闭环；只有 CP3 与完整 DoD 全部满足才 done。

## 7. 完整 DoD 与独立反例

1. 同一会话连续多轮真实输入保留正确顺序、来源和历史；运行中 steer 与新轮有确定语义。需续轮的同一授权目标沿既有目标/使命继续，停止一轮不冒充任务完成。
2. 一次目标可以完成超过两次必要模型交互。受控真实入口证明连续两次可纠正失败后第三次合法结果能被接收；真实模型另证明必要多步取材/行动/反馈，不用故障替身代签语义成功。
3. 记录每轮各自步骤数，数值可以不同；简单任务及时完成，不为达到 N/M 人为增加推理、计划或工具调用。
4. 首次、纠正和网络重发准确入账；网络 retry 不假增作者轮/计划进度，真正新逻辑模型步不被藏作免费 attempt。多工具结果逐项关联真实调用，非法调用不会被计作执行成功。
5. 总预算和必要局部策略一致，耗尽时准确说明并保留进展；明确继续的额度变化有来源，既有实际消耗与历史不被抹掉。
6. 取消触达 Provider/执行，取消后不派发后续新动作；steer 后旧目标的未执行动作失效或重新过门。取消与返回并发有唯一可解释结果。
7. durable 恢复核作品、会话、目标版本、权限、checkpoint 和真实效果，已完成写入不重做；bounded 入口不虚称可跨进程恢复。
8. 候选、说明、source/coverage、人工确认/采纳、作品隔离、版本、Why/Replay 仍成立；持续工作不扩大授权。
9. 旧失败原件及原预算保留；新模型/页面证据绑定新策略和受验源。适用完整工程门、现消费者迁移与可达文档完整，无平行历史或孤儿实体。

必须覆盖：持续同样无效输出；错误码相同但参数有进展；工具已产生效果而回执断流；取消后迟到结果；讨论被错误继承为执行授权；作者中途改目标；恢复时版本/授权变化；计划完成但目标未达；局部材料假称完整；某一内层循环绕过总账；一轮零步/单步/多步和多轮不同步数。

## 8. 与既有任务的责任及排期

- 从 B87 的 P2 反例承接通用接收反馈、局部两次硬限及相关循环政策；原件见 `artifacts/slice-verify/b87-r08-20261122/feedback-20261124-01/delivery-final-01.json`。P2 排版产品交付归 B90；已完成的 schema＋引用资格联合反馈不重复实现。
- B87 R08 保留意图、对象消歧、授权、材料来源/coverage 与说明真实性；R17–R19 保留既有不变量及实际改动回归。B91 的新运行目标独立验收，不设为 B87 整项前置；若保留判据确被本机制缺陷阻断，按具体场景记实际依赖，不能通过移交把 FAIL 改 PASS。
- 2026-11-25 历史调度见 [B87 §34](B87-model-interaction-request-projection.md#34-作者重新排任务顺序2026-11-25)：原定先交付 R17，再以 CP0 核 R08 §33 具体依赖；2026-11-26 最新作者调度由 [B87 §36](B87-model-interaction-request-projection.md#36-作者确认提前-b912026-11-26) 及本任务 §10 覆盖，提前开 B91 并在必要运行依赖解除后先补 R17。不能将两次改成任意更大数字、预判更多步骤能通过全部语义、或把 S4 超时直接归为本任务根因。B91 仍是独立 slice，不改变其完整 DoD，不自动成为 B87 全项前置。
- 已查重 [B77](B77-goal-centric-runtime-architecture.md)：其 Goal/EventEnvelope/WorkItem 所有权、Router–Worker、外部事件、lease/Watchdog、跨设备控制面和 R1–R7 属延期的整体目标架构评审。本任务仅在现有运行链内统一循环和资源政策，不恢复 B77 或复制其新架构，也不把其整体接受作为前置；等待/恢复的共同术语按实际责任映射，不重复建账。
- [B89](B89-author-controlled-execution.md) 负责有界委托、风险、撤销和自动采纳。B91 在已有合法授权内持续运行，每次续轮重新核定目标、预算与权限。
- B90 的排版能力可复用本任务已交付的公共运行机制；两任务 CP0 可独立进行，不互等完整 PASS。B91 在候选中优先于 B90；当前 B87 主线不因本次登记自动暂停。
- 以上为规划登记时的边界；CP0 最新具体映射、默认资源政策和契约变更见 §10。不得把方向认可、文档完成、机制验证、真实模型或产品完成混为同一状态。

## 9. 外部参考与恢复入口

本次只读核对 DSH 官方 `deepseek-ai/deepseek-harness`，参考提交 `4b399c39a6d1479cd84ca591b4d7c88e24d38a96`（2026-11-22）。参考其职责分层，不复制其实体、插件体系或所有默认策略：

- [Session 事件：Turn / Step / Attempt / ToolCall](https://github.com/deepseek-ai/deepseek-harness/blob/4b399c39a6d1479cd84ca591b4d7c88e24d38a96/docs/subsystems/session.md)。
- [Agent 循环实现](https://github.com/deepseek-ai/deepseek-harness/blob/4b399c39a6d1479cd84ca591b4d7c88e24d38a96/packages/core/agent-loop/src/agent.ts) 与 [输入/steer API](https://github.com/deepseek-ai/deepseek-harness/blob/4b399c39a6d1479cd84ca591b4d7c88e24d38a96/packages/core/agent/README.md)。
- [Goal 续轮驱动](https://github.com/deepseek-ai/deepseek-harness/blob/4b399c39a6d1479cd84ca591b4d7c88e24d38a96/packages/goal/goal-round-driver/README.md)：与普通轮内循环区分，不能据此另造本项目 Goal 实体或宣称无限自主执行。

恢复时先读本任务、NEXT、上述原设计和实际 owner，核最新 HEAD/WIP、目标判据及迁移清单。每批实施前封存 scope，按源码变化和缺失证据安排有限验证；次数配置改变需新证据，不回写旧窗口。登记阶段未运行模型、原生场景或生产改造。

## 10. CP0 开工及实证责任核定（2026-11-26）

作者确认「同意 可以开工」，R17 已验成果冻结并推送至 b59c7f662982e29c3203b510c58c4de6a056b791（clean/upstream 0/0），CP0 scope `artifacts/slice-verify/b91-cp0-20261126/scope.json` 在修改前封存。读取 AGENTS、项目画像、NEXT、原愿景/元原则与 UA-01、ADR-0021/0035、VS-00L、B87 §33/35.5、原 B91 CP；依据作者目标而非现实现裁决。原任务 §8 先 R17 签收的调度由 §36 覆盖；不重签旧场景、不重新发送模型输入。Contract/Invariant/Boundary/Consumer/Proof/Driver/Exploration 仍为 §5，新增实际 owner 映射见 UA-01 §6.1。本阶段新增生产实体/表/API=none，CP1 需要字段时先核当前记录/消费能力，不另建 Agent 框架。

### 10.1 实际依赖（不是把所有失败交给 B91）

| 失败/证据 | 已证运行事实 | 责任及不可推定 |
|---|---|---|
| R17 WR01（CP3 mission-01，原360s回合） | 14 POST/14 GET；Writer #12/#17 缺 companion title 正确拒收，#22合法，经过两次 continuation #19/#21，再进入 Reviewer #25；#25 HTTP200 后74.6s downstream_disconnect，无完整SSE；末态目标章PLANNED、0采纳、run bounded running/executing；本次结束前已有派生摘要。 | 现两次 exchange 硬截断及外层继续是确证的多层循环责任，B91统一；360s是外部验收等待，不证明产品额度耗尽/模型失败。真实 Reviewer 终局缺证仍属 R17，改造后有限补证，不预言必成功。 |
| WR01 计数 | 同一隔离 DB（immutable read，SHA f6186c60a37cd3d0ccaec75ddf10e0a0f512c3f4e6b2d5411314beef550cc141）：grant max_provider_calls=13，consumed provider_calls=8、execution_steps=3、steps=7、tool_calls=1；12 条 run-owned ProviderRun（11 completed,1 running），代理14 POST包含2条无工具辅助调用。 | 三种计数时点/归属不同，不能直接算超额或把2条维护全归 run；必须建立派发前统一准入、物理调用 ref 与终态结算、辅助 owner 对账。未证实际用户越权写。 |
| R08 历史诊断 R3、独立 T1/N4 | 两次接收拒收后未形成合法作者出口或候选；T1 另有消歧问题，N4 选择整章修订的文学判断本身不固定。R3 来自已撤销验收资格的错误作品原三轮（B87 §38），仅保留真实响应/拒收结构事实。 | B91 解决合法继续机会与完整反馈；适格独立场景的语义/对象/授权/说明仍由 R08 核定，不要求重跑 R3，不预设增加步数会修好歧义。 |
| R08 B33 S4 | 330s内未取得父终局、已有待采纳及派生维护，未授权采纳；清理后 run running。 | 与 WR01 一样先分 observer/runtime 生命周期；不把未闭环直接归模型，不把派生维护当零副作用。 |

来源：`artifacts/slice-verify/b87-r17-cp3-20261125/independent-live-review-01.json`（f66548ea7b1bc804398ee3f3b9b88c0b98b64d3ac4467ceda02c3e1351ee45fc）、其 mission-01 proxy 原始 HTTP/SSE、实际隔离 DB、`artifacts/slice-verify/b87-r08-final-20261125/final-independent-review-01.json`（c964f61b9c10c79b3a24c76b7b8576975f192f9ab85c8d7550dbc05818b855b1）。未重跑任何模型，不更改旧证据。

### 10.2 CP0 责任层及实施门

目标设计唯一落点：UA-01 §6.1（轮/步/尝试、资源准入、继续及终止）、VS-00L §16.7（交换反馈及废除目标两次常量）。保留旧历史文本。以下迁移清单以实查现源码为准：

| 现 owner / 实查入口 | CP1/CP2 必须收敛的事实 |
|---|---|
| `DialoguePlanningService.run_budget/3`、`routed_profile_budget`、`plan_overhead_budget`；`AgentRunBudget.for_plan/expand/authorized_expand` | 现 profile routing 从最大档＋探索 allowance 算预算，路由后 run_patch 又替换预算；for_plan 用 step_cost（正文2）作为额度，恢复公式仍 2×步数。迁唯一入场 grant/成本估算/授权扩额，先冻结各现入口有效 grant 数值与明确 author scope，消除任意局部2限制但不自动升至100硬帽、不以计划缩短/route 覆盖已用。 |
| `AgentRunServer.patch_plan_map/patch_budget/refresh_policy/sync_execution_steps/add_consumed_budget/observed_provider_calls`、selection recovery | 当前 cursor→execution_steps，部分选择归0；当前 max(结果增量,事件唯一ref数) 是下界式补账。累计准入/结算与 cursor 分离；选择 scope、计划修订、goal/steer 与恢复不清零。所有新物理调用派发前核同一额度。 |
| `ExecutionOrchestrator.gate_context_for_run` / `AgentRun.budget_exhausted?` / `AgentRunPolicy` | 当前任一维度0即整体 exhausted；改为按动作实际资源判定，继续逐调用权限/版本/来源 gate，零调用/零工具路径不被无关资源阻塞。policy 中 max_elapsed_ms/max_retries_per_step/no_progress_threshold 当前仅发现 domain 定义/校验，CP1/CP2 复核 schema/消费者后退役无效字段或收归真实政策，不静默启用。 |
| `NativeToolExchange.run/validate_options/retry_or_finish`、`AuthoringOperation.tool_execution_options`，`CreativeProvider.Real`、`ProseQualityEvaluator`、`AgenticPlanDraftPlanner`、`ChapterMissionService`、PendingArtifactWorkflow/ProseRevisionService | 现 native min(2,value)、应用 clamp 0..2 双顶；改用真实派发前同一准入/反馈、同一已许可工具与应用 validator，失败仍闭合，不建立外层重复调用。 |
| `JudgmentProtocol`、`DialoguePlanningService`、`ExplorationPolicy` | @max_attempts=2；普通2/续页8探索次数，路由 allowance 取 max_steps×2。迁同一资源政策及实际读取进展，保留续页资格、作品/范围/refs；不能只解除 Writer 而判断/探索仍早停。 |
| `Provider.Execution/Gateway/HTTP`、`ProviderActivityProjector`、`ProviderRunLog` | Gateway 真实物理 call_ref/run_ref，HTTP retry:false；普通 record_execution 与现维护 admit_operation 并存，统一真实准入与结算边界，现来源核验/事务保留。只在确有安全重发依据时新传输 attempt，未知效果不重做；canonical 不含预算进程/callback，不伪造作者身份。 |
| `FactInventoryService.do_extract` / `AgentRunFlows.FactInventory`、`ChapterSummaryGenerator/Maintenance`、`TranscriptCompactionSummary` / `AgentRunMaintenance` | 盘点固定一次纠错/瞬态重发与减半 fallback，维护另以 reservations 核额度。纳入实际 owner/统一准入，区分语义纠错、传输尝试、材料分批；维护和独立文本调用不得为当前角色伪造 IR run/author。 |
| `TurnInteractionService`、`AgentRunServer` 的 command/steer/stop/plan/候选 backstop、`AgentRunService.close_lost_bounded`、`AgentRunPersistence/AuthoringCheckpoint`、web/frontend 现状态消费者 | 复用原作者原话及 goal.version；同轮进展/续轮事件关联，外部观察不是终局。现候选预算 backstop 会直接构造 goal_satisfied，必须凭真实目标证据裁决，不以资源耗尽冒充完成。保留 bounded lost 条件终态/durable 恢复与授权、迟到取消/回执；映射 UI/Why/Replay，不能把 cursor 冒充累计。 |

### 10.3 已有默认预算基线及本次数值决策

实际执行 `MIX_ENV=test mix run --no-start` 调用现 public `DialoguePlanningService.run_spec_for_profile`，12个既有 profile 各构造 default、结构化 author_max_steps=1/3 三种输入，共36份实际 spec；Provider 回调设为调用即失败，不启动 AgentRun、不访问用户DB、不发模型。成功原件 `artifacts/slice-verify/b91-cp0-20261126/profile-grants-before.json`（SHA256 `200c310bd0cd40fc204e91ee94c816c691bcd47b4774c1e04906463f598297ea`）、同目录 probe log。下表为默认实际入口值（不是历史任务的理想值、不是路由后实耗），其余作者额度 variants 见原件：

| 入场 profile | max_steps | max_tool_calls | max_provider_calls | max_replans | max_pending_artifacts |
|---|---:|---:|---:|---:|---:|
| profile_routing | 28 | 6 | 33 | 1 | 3 |
| character_design_with_context | 5 | 5 | 8 | 1 | 1 |
| prose_drafting_with_quality | 6 | 3 | 11 | 1 | 1 |
| judgment_plan | 7 | 6 | 17 | 1 | 3 |
| plot_outline / character_evolution / world_building（各自同值） | 5 | 3 | 10 | 1 | 1 |
| prose_revision_from_findings | 6 | 3 | 8 | 1 | 3 |
| tool_confirmation | 4 | 1 | 15 | 0 | 3 |
| readonly_batch_context | 4 | 6 | 7 | 1 | 3 |
| ledger_reconciliation | 4 | 4 | 6 | 1 | 1 |
| fact_inventory | 4 | 2 | 7 | 1 | 60 |

现 `routed_profile_budget` 在目标 profile 基础额外加2步/2 Provider，再经 run_patch 覆盖入场额度；实际 WR01 的 8/3/13 与现 `dialogue_planning_service_test.exs` 的正文路由断言一致。**裁决（UA-01 §6.1）**：以已经准入的同一 root grant 为唯一资源边界，普通输入保留既有28/6/33入场 envelope，路由不把累计额度缩为13；direct 各入口仍按本表，不将普通额度移植给独立操作。目标 profile 的授权、作者显式 step scope、pending/backstop/replan 限制不因此扩大。只迁这组已存在有效预算策略到唯一 owner，保持既有绝对硬帽50/50/100，不默认授满；超限由原明确作者预算动作，硬帽不足则停止。数值不是长期最优性证据；首轮重构先以不新增总资源额度及准确消费为判据，后续根据真实成本/作者体验独立校准。CP1 验证迁移保持原入场 grant 与明确作者限制、取消路由覆盖及估算与授予混用；不得保留两套政策运行。

### 10.4 独立判据与下一执行点

首个 CP1 承重链按真实 WorkspaceChat→AgentRun→Judgment/plan/Writer/Reviewer→NativeToolExchange→ProviderRun→ToolResult/validation→UI 路径实施，先用受控序列独立证明：2次不同可修正错误+第3次合法结果，在同授权同操作内3个逻辑步/3次真实派发/1个有效执行单位且只一次有效工具效果；相同失败无新事实则有据停止；传输重发同一逻辑步但新物理 attempt，未知效果不重派；grant仅剩1时第2次派发前拒收；无工具回答不受工具额度0误阻断；路由、重规划、选择、取消/迟到、维护竞争不绕过账本，既有 scope/版本/采纳不退化。明确每一轮的开始/结束、回执、累计资源和真实副作用，三 wire 保持；在所有消费者迁移后删除失效局部入口/测试而非留双轨。CP2 补真实生命周期与 durable/bounded 反例；CP3 用已有原生 driver 与真实模型有界取证，区分确定性机制与真实语义。不能用扩大轮数或新默认次数刷 WR01。

CP0 的设计、实际入场数值基线、已有消费者和证据归属已落原契约；**下一执行点 CP1，先封存原生反例和实际准入失败序列，随后按同一 owner 纵切**。运行时代码、原生/实模验证尚未发生，B91 仍 doing；CP0 文档门禁及提交只签本阶段设计，不代签任何产品功能。若 CP1 核出额外未覆盖的当前消费者，补同一迁移清单和契约证据，不建新模块或为历史兼容并行。具体依赖解除且不退化后按 B87 §36 回 R17 缺项，不自动要求 B91 无关后果先全部通过。

## 11. CP1 实施 checkpoint（2026-11-26）

基线 65183bcc331348211efd1665bbb48d479b66dac1；修改前 scope `artifacts/slice-verify/b91-cp1-20261126/scope.json`。承接 §10.4 七问和原生/实模门槛，不降低完整 CP1–CP3 DoD。**CP1a 入场 grant 与计划/路由分权**：先撤销路由覆盖根额度及计划自动扩额这两个实际 owner；`AgentRunBudget` 唯一入场数值源，明确作者步数限制与 profile 的候选/replan 界限仍收紧。`DialoguePlanningService` 只发 profile 选择和计划，Server 以当前 run 的预算核 profile 限制而不是写回旧 snapshot 整份预算。计划不具有授予资源的权力；无生产消费者的旧 for_plan/expand 自动授予公式及专属测试退役，显式 author recovery 原入口暂保留（累计执行单位与明确授权扩额归 CP1/CP2 后续同一闭环，不宣称已迁移）。补查确认真实 AuthorActionConfirmation→ToolConfirmationRun.run_attrs 的入场额度为14调用，与 CP0 `run_spec_for_profile(:tool_confirmation)` 的15不同（后者多1来自旧计划开销公式）；两种已有实际入口分别明确入场身份并由同一 owner 持有，不让14变15或反向改变原规格基线。生产代码无新模块/表。初次独立反例在旧源码 21 tests / 5 failures，`root-grant-red.log`，36入场规格断言成立；路由后的根额度/author cap 反例失败，说明不是初始 grant 问题。后续需核 plan patch 不增 grant、真实原生作用边界。CP1b 接现 Execution.with_admission/ProviderRunLog/Server 的真实派发占用与结算，CP1c 同一准入下迁交换、判断、探索的多步反馈。不得先放开局部2而让实际派发无限制；CP1a 不代签调用预算、轮步或 R17 终局。

CP1a 已迁入场策略、真实确认入口（14）与显式构造（15）、路由限制、删除 plan 自动扩额及旧字面预算死分支；`run_patch` 只携带 profile 身份，由 Server 对当前 grant 收紧候选/replan，不再接受整份预算替换；AuthorActionConfirmation 不改变原 grant。专项90/90、全量 mix check 3867/3867、ADR33/33、I-CACHE 通过；随后仅新增 actual Server 七步计划不能自行扩额的独立测试（1/1），生产源码未再变。模块规模、diff-check 通过。冻结单次原生 `b71-authoring-profiles`（原角色创作/Why 单作者输入、原 seed、slice_verify、原驱动预算），验收原场景原判据及独审实际 run grant=28/6/33、profile pending=1、未采纳无权威写，保留实际消耗与原证据。仅为本 checkpoint 的实际消费者证明，不代签 R17/R08、B91 整体或多步反馈。原生执行 `root-native-01` 与后续绑定只认实际结果。

`root-native-01` driver0/runner1、无通过 summary/binding；唯一失败 `pending_character_remains_tentative`。实际 WS 同一 run 先 :agent:3 角色读取（无候选），后 :agent:4 两条 character_seed 均 TENTATIVE；实际 native driver 已按 last 选择 :agent:4，旧 CHARACTER_SPEC 却 first。隔离 DB 确认 run completed、grant 28/6/33、pending上限1（一次候选集）、consumed2 Provider/2 tools/2 execution units，原前后 production counts 完全相同、author_action_receipts=0。不是证实的越权采纳，亦不能直接代签原 runner。只修现验收器与真实驱动末次结果选择对齐，并增加 run/parent/turn 一致性断言；保留全部旧判据和失败原件。现 authoring_run_evidence 的首末、foreign run、真实终态负例继续验证。确定性同场景前向复验一次 root-native-02，不刷实模，不改变生产源码。

CP1a 限定机制验收通过：root-native-02 原生 16/16、driver/runner/binding 均 0；独审 11 条同一 run 状态消息均保持 grant 28/6/33，角色候选上限 1，真实 2 次 Provider、2 次工具、2 个执行单位，2 条 TENTATIVE 候选，author_action_receipts=0，权威数据计数一致。验收器 Node 回归 136/136；独立证据 `artifacts/slice-verify/b91-cp1-20261126/root-grant-independent-review.json`（SHA256 `9e7f7ff832620c6858a33f1f481b076017a762e4e1b677872a9f719fce634482`）。统一工程门禁通过（manifest `artifacts/slice-verify/task-completion-20261125T175920Z-7477/manifest.json`，source fingerprint `97b51a75885e9c4ebe242d6b38bdaeb7390285cf0f67554fb9056e30f755efcf`）；静态扫描 20 项通过、1 项失败（Gitleaks），7 条已登记发现、改动文件命中 0，6 条误报、1 条历史接受风险，保留检测规则及既有处置，不重写历史。该 checkpoint 未调用实模，CP1b 派发准入与事实结算、CP1c 多步反馈及 CP2 轮步/生命周期均未闭环。下一执行点 CP1b；完整 B91、R17、R08 不代签。

## 12. CP1b 开工（2026-11-26）

基线 fc22ccab50c8a6ac36d583ea7e589533c89029a0，clean/upstream 0/0，修改前 scope `artifacts/slice-verify/b91-cp1b-20261126/scope.json`。Contract UA-01 §6.1/VS-00L §16.7、Invariant 每个真实物理调用准入前唯一占用、明确派发后一次消费、无派发证据且不确定时保留占用；Boundary 现 AgentRunServer→ProviderActivityProjector/Execution.with_admission→Gateway/AdapterExecution→ProviderRunLog 的现 immediate 事务及既有 ProviderRun/Event；Consumer 普通创作/判断与现会话维护的真实派发；Proof 两独立 SQLite 连接争最后一份、重复 ref、局部拒收、失败/取消、已知未派发、未知结果与作用域负例，再核实际 native run；Driver 复用现 B71/WR01 原生场景，不增加产品测试入口；Exploration 非作品要素物化，现来源和 gate 不变。现 Gateway.with_admission 已支持真实初始化身份；ProviderRunLog 现 admit_operation 只锁压缩源资格，普通事实由 stage sink 写入；同一 SQLite immediate 事务可统一核累计真实占用，不新增账本表、reservation entity 或并行计数器。物理消耗按真实 dispatch/响应事实，未派发释放仅凭明确本地终局事实；失败终态本身不是未派发证明。先落实原子准入/结算事实及真实消费者，随后迁移现 Server 的结果/事件补账和其余维护入口；不解除固定两次、轮步及独立后果不提前签收。

### 12.1 CP1b.1 原子准入与物理调用事实（限定 checkpoint）

- 唯一现账本 `ProviderRunLog` 的 immediate 写事务先核同一 run 的 consumed + reserved，再提交唯一 initialized，普通 `admit_execution/3` 与真实压缩来源核验 `admit_operation/4` 共用容量门；禁止重复物理 run/call ref，普通事实的 owner 绑定不可改写，不新增实体、表或 schema 兼容旁路。确证 dispatch/chunk/usage 或 completed 一次消费；已知本地未派发且失败/取消终局才释放；缺证/未知仍占用，正向派发事实优先于冲突的未派发记录。
- 实际 AgentRunServer 命令序接入现 Execution.with_admission，核当前 task PID/ref、run/work/session/parent、目标版本、当前 step/maintenance source 与中断状态，使用 live grant 而非快照旧值；普通创作/判断由 ProviderActivityProjector 传入现 Gateway，压缩沿原来源事务进入同一容量 gate。真实 owner 已准入的记录不得受可选 telemetry 写入开关关闭。局部两次限制、既有业务授权/采纳门及默认额度均不改。Gateway 路由失败和各 adapter 的明确本地鉴权/能力/请求拒收写入显式 request_not_dispatched；默认 SSE 在 HTTP owned worker 退出前已冲刷 attempt 通知、确认尚未 attempt 的取消才释放，注入传输和未知错误不假定未派发。将现传输超时取值职责迁回 TimeoutPolicy，不改变原时限；保留模块规模及 Credo 门禁。
- 先行 5 个持久准入反例（含独立连接争最后一份额度、重复身份、真实失败/释放/未知、跨 run 归属）red 因新 API 未存在；随后 persistence + recovery 专项 50/50，runtime/maintenance 专项 115/115，Provider 传输 462/462；直接摘要测试的旧 snapshot 缺依赖与旧 preflight 事件断言已在测试边界显式修正，来源验证 18/18。全量最终 `mix check` 3874/3874、ADR33/33，原生 `admission-native-03` B71 角色场景 16/16，独审隔离 DB 同一 run grant 33、真实2条已准入 completed ProviderRun、各1条 dispatch、consumed2、无权威写入/采纳；`artifacts/slice-verify/b91-cp1b-20261126/admission-native-03/independent-admission-review.json` SHA256 `80ff62cac5d4e6a958be858bceae688158fba728bb82e4987c1c5258197743f3`。三次原生绑定均通过，后两次因 fixture 与静态职责修订重新绑定实际源码，不重复实模。首次全量 8 个 fixture 缺依赖及首次静态 9 条 touched Credo 问题保留原日志；最终统一工程门禁 `artifacts/slice-verify/task-completion-20261125T182654Z-19509/manifest.json` completed，20 项通过、1 项失败（历史 Gitleaks），7 条既有处置、touched=0；未改检测或历史风险处置。证据只签本限定 checkpoint，未调用实模、未签完整 CP1b/CP1c/CP2/CP3。
- **下一执行点 CP1b.2**：将 AgentRunServer.add_consumed_budget/AgentRunBudget.observed_provider_calls/AgentRunMaintenance.provider_budget_exhausted? 等现 max(结果增量,事件ref)/行数估算迁至唯一持久物理事实，明确 consumed/reserved 分投影和故障闭合，避免已知未派发虽释放却被旧计数提前停等；核剩余 run-owned 辅助调用（章摘要/材料维护等）实际归属与准入，不把独立操作伪装为本 run。按实际授权与消费证明最后一份额度、暂停/目标版本变化/维护竞争及恢复反例；删除失效的生产补账接口，不保留双轨。CP1b.2 核定闭环后才进入 CP1c；R17 WR01 和 R08 仍等待实际依赖解除，不提前代签。

### 12.2 CP1b.2 执行 checkpoint：容量读取同源（2026-11-26）

作者本轮确认继续 B91；本地开工 HEAD `ace3f7f7`，工作区干净。依据 UA-01 §6.1 已冻结的 consumed/reserved 分账，先迁真正的容量读取消费者，不改变根 grant、工具资格或默认额度。

- 实查 `AgentRunMaintenance.provider_budget_exhausted?` 将全部 ProviderRun 行数（含已明确未派发并释放的行）与旧消费计数取 max，导致 Server 继续执行与显式维护入口都可能误停。现 `AgentRunBudget.provider_budget_exhausted?` 统一消费 CP1b.1 已有 `ProviderRunLog.budget_usage/1`（consumed + reserved）；迁两处消费者，删除原维护层行数估算，未增表、独立计数器或兼容路径。此查询不是派发授权，真正准入仍在既有持久原子事务中。
- 独立反例从实际 AgentRunService 启动：根 grant=1，持久已确认未派发的终局行仍存在而 usage=0/0。旧实现不能进入 planner（修正测试 fixture 的必需 step_id 后，red 为 1 test / 1 failure）；新实现实际进入等待作者并允许同一 run 的维护摘要，最终两条物理记录、consumed=1/reserved=0、run 投影=1。维护 runtime 专项 8/8；format、diff-check、零警告 compile、xref、arch-check、module-size、NEXT 检查通过。未新增产品验收入口或实模请求。完整 CP1b.2 的原生证据仍缺，不能以本 checkpoint 的局部通过代签。
- 剩余同一闭环：`AgentRunServer.add_consumed_budget` 仍依赖结果次数与事件去重，`AgentRun.budget_exhausted?` 仍消费旧投影；普通 task DOWN 直接终态、维护 task DOWN 有独立计数、durable 还原仍需同源核定。需迁实际消费及占用、错误/恢复及停止判据，废弃旧补账函数（测试替身的合成次数不能充当物理证据）。章摘要实际发现两类独立后台入口：`NovelApplication.chapter_summary_maintainer` 在采纳后异步启动，`maybe_schedule_summary_repair` 由读摘要惰性触发后台补做；不能只凭读操作触发便归属当前 run，下一步核实合法 owner/派发政策和所有同步 run-owned 辅助调用。B91 继续 doing / CP1b.2，R17/R08 依赖未解除。
- 本 checkpoint 提交 `eda0b274`。`mix check` 3875/3875、ADR 33/33、I-CACHE 通过；原 CP1b 开工 scope `artifacts/slice-verify/b91-cp1b-20261126/scope.json` 的统一工程执行绑定 `artifacts/slice-verify/task-completion-20261126T030614Z-74604/manifest.json` 已验证，20 项通过、1 项失败（既有 Gitleaks 历史告警），7 条既有处置、touched=0。首次独立静态扫描因缺 scope/manifest 失败，后以实际原范围复验消除该流程失败，不追造基线。未改变检测规则。此记录为验证后文档回写，不冒充原冻结源码；未运行新的真实页面/实模，CP1b.2 未签收。

### 12.3 CP1b.2 执行 checkpoint：任务终局消费投影同源（2026-11-26）

- 作者确认开工；基线 `0172c8a3`，clean，本地领先远端 2；修改前实际封存 scope `artifacts/slice-verify/b91-cp1b2-settlement-20261126/scope.json`。沿 §10.4 / UA-01 §6.1，不增加 grant、表或生产测试入口。先经实际 AgentRunService→Server→Gateway 与既有受控 adapter 构造四个独立反例：结果自报 7 而持久事实 1；派发后 task DOWN；未知派发保留占用不算消费；明确未派发而自报 1。初次 red 为 4 tests / 3 failures，迁后 4/4。
- `AgentRunBudget.reconcile_provider_usage/1` 只取 `ProviderRunLog.budget_usage/1` 的 consumed，普通完成、任务 DOWN、维护任务结束统一在处理业务结果前结算；读取账本失败时不造零消费，按失败收口并保留已有事实。已确认未派发释放与未知保留占用均沿 CP1b.1，容量仍读 consumed+reserved。删除 `observed_provider_calls`、Server 结果次数合并/默认1、维护独立计数及摘要返回次数接口；摘要来源覆盖与持久校验不改。工具/replan 事实迁移及动作级 gate 不由本次 Provider 终局结算代签。
- 应用层首轮 1762 tests / 16 failures（原件 `artifacts/slice-verify/b91-cp1b2-settlement-20261126/application-migration-01.log`），核定为合成计数及失败替身缺物理派发证据。事务/历史夹具显式经持久准入和 dispatch 事件构造证据，不从结果次数生成；失败替身无 dispatch 不再当已消费（仍核保留占用）；原业务/交付断言保持。新测试支持模块位于现 test/support，修正最初 test_helper 过规模，不增生产模块。迁移专项 117/117；清除旧摘要次数接口后，最终结算、摘要、来源与维护 runtime 专项 30/30，零警告 compile、diff-check、module-size 通过。测试摘要接口的次数断言改读持久账本前后差，终态写入失败反例先持久实际派发，再注入失败。
- 待同一闭环：durable 恢复和运行中快照需从现账本核定累计消费/占用及故障闭合；现全局预算停止条件需改为真实动作所需资源；核 §12.2 的章摘要后台归属与同步 run-owned 辅助调用，随后用原生实际链验证。未新增实模调用，未解除局部2、未扩大授权；B91 仍 doing / CP1b.2，R17/R08 不代签。

### 12.4 CP1b.2 执行 checkpoint：恢复、回执及状态投影同源（2026-11-26）

- 作者确认剩余方案开工；基线 `9285c2bb`，clean，ahead 3；修改前实际封存 `artifacts/slice-verify/b91-cp1b2-recovery-20261126/scope.json`。沿 UA-01 §6.1 与 §12.3，准入仍由 Server 命令序和原子账本决定，读取投影不授予执行权。独立 red 23 tests / 5 failures（`recovery-red.log`）：任务在途的占用与消费、失活 bounded 收口、durable 离线恢复、账本不可用、Activity 读取。未新增产品实体、表或兼容计数路径。
- `AgentRunBudget.provider_usage/2` 从现账本一次读取 consumed/reserved，并按已存在的根 grant 派生 available（grant 缺失为未知）；`reconcile_provider_usage/1` 用同次结果投影现 run consumed。`AgentRunService` 的 live/state/reconnect/receipt/durable 恢复统一读取；失活 bounded 条件更新复用 immediate 事务核真实消费，账本不可用不提交伪收口；无进程不授予执行权、不自动派发。原终态快照在结算失败时可保留最后已知数字，读恢复后从实际账本重新投影而非伪造一次历史 checkpoint。`AgentRunState` 纯投影、Channel 和 Activity 消费同一 `provider_usage`，迁现 schema 与对应生成物；无关 author-visible 格式生成差异不保留。读取非授权、actual gate 和跨时刻生命周期仍按原 owner/CP2 核。
- 恢复及维护专项 31/31、零警告编译、module-size 通过。账本不可用的维护旧反例现在先明确读取失败，恢复后读到实际消费2、故障时持久快照仍1。持久层移除事务内重复 miss 查询/分类，未放宽规模门槛。后续同一闭环仍包括实际动作资源准入与按真实阻塞停等、显式扩额正确计入未决占用、同步辅助调用及独立后台 owner 审计；原固定2限制归 CP1c。未调用实模，未签完整 CP1b.2/R17/R08。

### 12.5 CP1b.2 执行 checkpoint：Provider/工具动作准入与作者扩额（2026-11-26）

- 作者确认继续；开工基线 `71d367c3`、clean、ahead 4，修改前封存 `artifacts/slice-verify/b91-cp1b2-action-20261126/scope.json`。契约 UA-01 §6.1 与本任务 §10.4：一个资源耗尽不阻断不消费该资源的真实动作；明确作者授予才改变根 grant。实际 Gateway 原子准入拒绝仍按现 owner 命令序、同一账本裁决；工具 gate 只核实际 capability；串行 run 的批量读取在第一个真实读取前按全部需求核可用工具槽。未增表、生产实体或兼容路径。
- 先证反例：作者扩额在 grant=1、consumed=0、reserved=1 时被旧消费判断拒绝（`expansion-red.log`，6 tests / 1 failure）；Provider=0 错拒只读工具（`gate-red.log`，37 tests / 1 failure）。撤销 Server 全局 Provider/工具耗尽停等及 Orchestrator 重复预算耗尽判定；保留执行单位与 replan 原上限，待其事实/游标分离。实际 Provider 准入拒绝、工具预算 gate 和真实批量需求不足走已有作者预算恢复面。普通模型纯回复、只读批量及零资源收束不受无关额度误阻断；盘点、台账核对、修订、确认、正文等实际入口先核工具额度或消费已有 gate。自动维护不再依赖无关工具/执行预算，真实摘要仍按既有 Provider 准入。
- 作者扩额与动作预览按现账本 consumed+reserved 与现根授权核定；沿用原恢复策略及绝对硬帽50/50/100，未决不转消费、不释放。真实4项只读、grant=3 时不启动任何读取，作者 `:next_step` 授权按实际需求扩至4，再完整读取并结算4；无计划时允许实际预算 checkpoint 的下一步授权。未新增自动扩额；选择范围原执行单位重置问题仍待闭环。
- 专项领域14/14、应用117/117（含实际 Gateway 准入、独立批量反例、G8 恢复与维护），零警告编译、Credo strict、module-size、diff-check 通过。首次全量 G8 测试直接终止 Server 时发生 Sandbox ownership 丢失（`mix-check.log`）；G8 目的为从已提交 canonical checkpoint 恢复而非在事务中杀进程，测试先同步核当前 task=false、awaiting_author 安全点，保留原恢复及无重放断言；单项复验1/1。全量复验结果单独记录，不用专项代签。
- 范围限于本轮资源隔离与真实阻塞/扩额。工具效果及异常消费持久事实、执行单位与计划游标分离、replan 事实、选步恢复动作资源核定、局部交换 preflight 及剩余同步辅助调用与独立后台 owner 仍须核实；尤其原固定两次限制属于 CP1c，未解除。不得以本 checkpoint 签收完整 CP1b.2、CP1c、B91、R17/R08。未调用实模。

### 12.6 CP1b.2 执行 checkpoint A：执行单位事实与计划导航分离（2026-11-26）

- 作者确认 A→B→C，开工基线 `57cc6b66`，clean、ahead 5；修改前 scope `artifacts/slice-verify/b91-cp1b2-units-20261126/scope.json`。实际 run 的三项独立先行反例 `units-red.log` 3/3 失败：任务异常退出不计已开始单位、选步重置累计消费、最后一单位耗尽后阻断零资源终局判断。迁后 `units-green.log` 3/3 通过。
- 现 Server 命令序核当前 task owner、run/goal/step 身份、状态与真实执行单位容量，复用现持久事务同时提交 `execution_unit_admitted` 内部 AgentEvent 与累计消费后才允许执行。不增表、独立账本或产品测试入口。任务 DOWN 保留已准入单位；提交失败不派发、不消费。撤销结果游标推算、重置和 runtime steps 的回退；计划展示、选步、剩余计划及作者扩额分别消费游标与累计执行单位。根 grant、绝对上限及现显式恢复策略不扩大；初始 context/judgment 不算执行单位，单位内模型交换不重复准入。全局停等移至实际单位准入，零单位终局仍可完成。
- durable checkpoint 单独保存 plan_version、agent_plan_cursor 和累计消费；同版本失活恢复仅还原读取投影，不授权或重放，版本/其他 stale 不恢复导航。新增 SQLite 准入提交失败与 durable 选步恢复两反例。迁后专项领域14/14、应用12/12（含五项独立新反例）、零警告 compile、Credo strict、module-size、diff-check 通过。初始夹具错误已纠正；首次离线导航反例暴露 runtime_not_live 与真正版本失配须区分，已按原恢复安全边界修复。
- 本 checkpoint 仅 A，完整 CP1b.2 未签收。下一步 B 核真实工具效果/异常结算、replan 准入与事实、剩余辅助调用实际归属，保留独立后台操作 owner；再 C 统一反馈与进度/无进展收束后解除局部固定两次，补原生证据。不改默认 grant，不把真实模型输出当作资源授权，未调用实模，不代签 CP1c/CP2/B91/R17/R08。
- 全量 `mix check` 3894/3894、ADR 33/33、I-CACHE 通过（`artifacts/slice-verify/b91-cp1b2-units-20261126/mix-check.log`）。统一工程门禁 `artifacts/slice-verify/task-completion-20261126T052631Z-11576/` 前11项 PASS，停在 Hex `mix deps.audit`（raw 日志为空），执行在 240s 超时终止；未取得完成绑定，不宣称静态扫描整体通过，不改扫描规则、不跳过依赖审计。保留实际工作区，待门禁复验通过后提交本 checkpoint；阶段 B/C 尚未开工。

- A 复验：Mac 系统代理已启用但 WebCodex Shell 没继承代理环境，直接访问 GitHub advisory repo 超时；仅本次门禁进程注入现代理并核远端 HEAD 与本地 advisory checkout 一致（`794f960159d7afe2f8049e36e941472d99c0bc65`），Hex audit 无已知漏洞。统一工程门禁 `artifacts/slice-verify/task-completion-20261126T053520Z-14590/manifest.json` completed，20 项 PASS、1 项历史 Gitleaks FAIL，既有 7 项处置、touched=0。A 提交 `d989ec56`（clean、ahead 6），无 push。

### 12.7 CP1b.2 执行 checkpoint B1：真实重规划事实与候选预算停等（2026-11-26）

- 作者确认开工 B；基线 `d989ec56`、clean、ahead 6，修改前 scope `artifacts/slice-verify/b91-cp1b2-effects-20261126/scope.json`。契约 UA-01 §6.1：重规划是被接受的计划修订事实，不是 step 结果报数；候选上限只约束追加候选，不是目标完成证明。独立先行 `revision-candidate-red.log` 5 tests / 5 failures：修订后实际工作已开始但持久 replan=0；grant=0 仍执行修订；结果自报99被累计；满候选阻断只读；额外候选被伪报 goal_satisfied。迁后五项均通过，追加事务失败及作者再授权、profile 限制不抹去已记录作者授权的反例。
- 复用 Server 当前任务/goal/step owner 检查与现 snapshot 事务；实际修订采用同一个同步 plan 决策边界，先核 replan 容量、同一决策 ref、提交现 `plan_revised` AgentEvent、计划版本和累计次数，再允许实际执行；终局修订同源，steer 走同一决策边界，废除异步阶段事件提权和结果 `replan_count` 补账。事务失败不派发、不消费；任务 DOWN 保留已提交修订；普通执行只核自身 execution grant。各 flow replan 预判归 AgentRunBudget。作者在真实停等点补方向的原有一次 retry 政策迁 AgentRunBudget、同根硬帽约束，只有明确停等理由才授予；profile 限制保留既有 steer budget_expanded 事件证明的授权下界，不增持久字段/实体。候选上限核实际计划写意图，允许只读/收束，拦新增候选并诚实 awaiting_author；旧测试的假完成判据由 §6.1 替代，保留禁止额外执行与不丢候选断言。历史 §6 backstop 加 superseded 提示，不改历史事实。
- 原场景首次回归 66 tests / 1 failure（仍要求候选上限直接完成）；据上层契约修正，后续相关 71/71、74/74，最后独立资源与预算专项14/14，零警告 compile、Credo strict、module-size、diff-check 通过。未运行实模，不代签原生/CP1b.2/CP1c/B91。已核章摘要及后续账面维护属于采纳后独立后台操作，读摘要惰性补做同属独立任务（cap2/次），不伪归当前 run；仍需 B2 核实际入口的有限执行/归属。B2 聚焦 AuthorizedToolExecutor/Toolbox 共同真实派发边界、探索/批量读取和直接盘点/修订入口，删除 Server 结果 tool_call_count 补账；核剩余局部 preflight 及选步实际需求，不借本 checkpoint 签收工具消费。
- 全量 `mix check` 3901/3901，ADR 33/33、I-CACHE 通过（`artifacts/slice-verify/b91-cp1b2-effects-20261126/mix-check.log`）。本次 UI 变更范围判定 false；完整 B2/CP1b.2 原生及实模验收未发生。

- B1 提交 `63e6406e`（clean、ahead 7），统一工程绑定 `artifacts/slice-verify/task-completion-20261126T054902Z-18868/manifest.json` completed；20 PASS / 1 既有 Gitleaks FAIL，touched=0，无 push。

### 12.8 CP1b.2 执行 checkpoint B2：真实工具准入及累计消费（2026-11-26）

- 作者确认开工；基线 `63e6406e`、clean、ahead 7，修改前 scope `artifacts/slice-verify/b91-cp1b2-tools-20261126/scope.json`。UA-01 §6.1：同一实际工具 ref 只准入一次，拒绝或事务失败不派发；消费是已准入动作，不是结果成功数量。先行实际 AuthorizedToolExecutor/Toolbox/registry 反例 `tools-red.log` 4/4 失败：真实调用完成但持久消耗为0，重复 ref/剩余额度可被复用，前置拒收与自报99混淆，事务失败未阻断。迁后 `tools-green.log` 4/4。
- 复用 AgentRunBudget 当前 task/goal/step owner 与 AgentRunServer 同一命令序、snapshot 事务；registry 在授权/注册/grant/选项检查后、adapter 实际进入前同步核当前额度、唯一 ref，并原子保存现累计 tool_calls 与内部 `tool_admitted` AgentEvent（refs + tool_name/decision_ref，无原始 payload）。失败不执行，任务 DOWN/取消不抹掉已准入事实。回调只在本地 snapshot/执行 options，不进入模型请求；独立无 runtime 操作保留原执行策略。已迁七个 TurnExecutionService flow、绑定正文与 pending/adopted revision、直接盘点/台账、计划与判断探索、并行批量读取；整组读取先一次准入，记录的是被批准派发的动作，不宣称每个子任务已实际完成。删除 Server 的结果 tool_call_count 增量，保留本地工具 session 计数仅作单操作 trace/报告；原 ToolRequest 幂等与写入/采纳 gate 不削弱。实际工具容量拒绝走已有预算停等；作者改向导致旧目标的准入拒绝时，保留 canonical、不推进旧游标、不发布旧结果，同一 run 继续新方向。未新增生产模块/表或双账本。
- 首轮专项 115 tests / 14 failures（`tool-migration-01.log`）：结果提交夹具缺真实准入事实、旧探索零工具口径、steer 准入拒绝续行。事务夹具显式调用当前 task 的准入命令记录独立事实，不再从结果造消费；取消夹具先提交实际准入才通知取消边界；真实探索计为工具、不增 Provider；原语义/来源/提交断言保持。次轮 115/114，steer 单项复验通过（旧目标拒收、新方向重新读取、原始 steer 文本与来源完整；实际测试耗时 587.8ms，等待由原500ms改1s并明确等待拒收事实）。首轮全量应用 1788/1785，剩三项旧探索计数；核对 B29 两次 archive_read、混合计划 memory_recall + world_building 的真实请求与持久事件后迁断言，保持原候选/来源及无新增权威写入断言；专项 12/12。全量复验另记。
- 本 checkpoint 只签真实工具准入与累计消费，不代签 CP1b.2/CP1c/B91/R17/R08。剩余现 `AuthoringOperation`/PendingArtifactWorkflow/ProseRevisionService 局部 Provider preflight、作者选步动作的真实需求及剩余辅助调用归属与有限策略，以及完整 CP1b.2 原生验证。CP1c 才解除局部固定两次并以真实反馈/进展收束，不提前改变默认 grant、不重复调用实模。
- 全量复验 `mix check` 3905/3905，ADR 33/33、I-CACHE 通过（`artifacts/slice-verify/b91-cp1b2-tools-20261126/mix-check-rerun.log`），零警告编译、Credo strict、module-size 通过。原生及实模未运行。

- B2 提交 `f229a48e`（clean、ahead 8），统一工程绑定 `artifacts/slice-verify/task-completion-20261126T060740Z-24013/manifest.json` completed；20 PASS / 1 既有 Gitleaks FAIL、7 项既有处置、touched=0，未 push。

### 12.9 CP1b.2 收尾：选步需求、实际 Provider 准入及辅助 owner（2026-11-26）

- 作者确认继续，基线 `f229a48e` clean/ahead8；修改前 scope `artifacts/slice-verify/b91-cp1b2-close-20261126/scope.json`。先行独立反例 `selected-red.log` 1/1 失败：真实只读批次需要4工具，作者选中 read+finalize 却获3工具。恢复预览从同一账本读一次占用；single-step 预览与执行均按依赖扩展后的实际范围使用同一 remaining_plan grant；只有选中实际阻塞步骤才继承已知工具需求，不把同目标未选步骤的需求强塞给选择。未核定的 scope 不能获扩额，硬帽保持。迁后 `selected-green.log` 15/15。
- 真实 PendingArtifactWorkflow + Gateway/Server fixture 两项反例 `revision-red.log` 12 tests/2 failures：错误旧消费投影导致尚有真实可用额度时拒绝，并在真实额度为零时错误 run_failed 而非作者停等。runtime-owned 交换不再用快照余额缩减局部 native 交换额度；真实工具与 Provider 分别在既有实际准入边界核定。独立有限操作仍按显式供给的预算与 NativeToolExchange 唯一局部上限校验（不增第二份局部2常量）；绑定正文修订移除额外工具预判；pending/adopted/chapter 同源，维护预判读取统一持久 usage 并区分账本不可用。实测已知 grant=1、旧投影=99 仍只发生1条真实 Writer 派发；grant=0 不派发、停等、工具准入1（确已进入 adapter）。迁后修订专项55/55；原稿缺失旧夹具的 consumed_budget 空 map 改为明确的零工具/Provider 消费，不放宽缺失预算规则，原不派发与缺原稿断言保持；单项复验1/1。
- 核生产实际 owner：AgenticPlanDraftPlanner、判断入口、FactInventory（含批次回退）、正文使命/Writer/Reviewer、各创作和修订入口均经 ProviderActivityProjector 绑定实际 run/step，TranscriptCompactionSummary 经现维护 owner/admit_operation 绑定无 step 的同一 run；章摘要默认生成器为独立采纳后文本操作（canonical task source refs，单次调用），惰性修复在 BackgroundTaskSupervisor（cap2/次），后续 LedgerMaintenance 为确定性账面扫描而非模型调用，不伪归读摘要的当前 run。保留有限独立操作，未新增模块/表；旧快照仅为报告视图。CP1c 的固定两次交换与反馈/进展收束未修改。
- CP1b.2 资源机制验收通过，代码提交 `8ff8adf6`。全量 `mix-check-rerun.log` 3908/3908、ADR33/33、I-CACHE、Credo strict、模块尺寸、warnings-as-errors、diff-check 通过。原生既有 `b71-authoring-pending` 真实 Tauri/AX 确定性场景89/89，`artifacts/slice-verify/b71-authoring-pending-tauri-native-b91-cp1b2-close-01/summary.json`；绑定 `artifacts/slice-verify/b91-cp1b2-close-20261126/native-01/execution/binding.json`，执行前后源码指纹 `c0527d47e22ccd7f4af8de642001f6cff973219f1ad98d6e9fb81419259389c1` 一致。原生隔离库和实际 WS 独立只读核验 `artifacts/slice-verify/b91-cp1b2-close-20261126/native-01/independent-resource-review.json`（SHA256 `1fb60fab4dc464ae1d983beaacd85191d040ccbc6de41d6e2c21e899e347c6d8`）：source/revision/followup 分别实际 Provider 1/2/1、工具0/1/0、执行单位0/1/0；23条 WS 状态与持久账本口径一致，终态未决占用均0；原生采纳、放弃、回放、恢复均未额外派发 Provider。统一工程门禁 `artifacts/slice-verify/task-completion-20261126T062605Z-30133/manifest.json` 已验证 completed：20 PASS，1 项历史 Gitleaks FAIL（既有7条处置，6误报、1已接受风险，本次触及0），未降低政策。代码提交后仅回写任务证据与排期，不冒充原冻结源码。CP1b.2 本阶段资源机制闭环，下一执行点 CP1c；固定2次交换仍未解除，未调用实模，不签收 model_semantic_correctness、CP1c、CP2/CP3、B91 完整 DoD 或 B87 R17/R08。

### 12.10 CP1c checkpoint A：原生工具交换内 N 步有效反馈（2026-11-26）

- 作者确认开工；基线 `45f36a7d` clean/ahead10；修改前 scope `artifacts/slice-verify/b91-cp1c-exchange-20261126/scope.json`。UA-01 §6.1、VS-00L §16.7 目标判据不是放大局部次数，而是在同一已授权逻辑链以真实派发前准入、有效反馈与进展收束。实际 PendingArtifactWorkflow + Gateway/Server 的先行反例 `exchange-red.log` 15 tests/2 failures：2 次不同拒收后第3次有效响应无法到达；grant=2 的真实额度停止被旧局部2伪装为 run_failed；重复参数反例原先碰巧因局部2通过。
- NativeToolExchange 消费既有完整 Execution dependency，只有已绑定真实 Gateway admission 的依赖且未设置显式局部上限时，才把可继续容量交真实 owner；缺少该依赖的独立交换仍保留已有有限2（包括显式小额度）。不授予新额度、不改根 grant、无新模块/表。Writer、Reviewer、plan draft、mission 均传完整依赖，revision/trace 同源报告局部上限；run-owned 无局部上限表示 nil，不用2/实耗冒充 grant。按同一操作内真实拒收响应的工具名/参数、内容及具体反馈事实判断重复，去掉响应物理 ID 与 raw wire 差异的伪进展；拒收回执仍闭合原 call_id，重复签名停为 no_progress，保留原拒收原因。实际 Gateway not_admitted 不重试、不计作已派发；运行态普通传输错误暂保守停止，不把未知派发作为可重发证据。独立有限传输策略暂不改变；CP1c 下一 checkpoint 仍须接 Execution 完整物理错误事实、确证安全重发与逻辑步/attempt 身份，不能以现 session 局部计数代签全部物理事实。
- 专项 `exchange-green.log` agent30/30、应用15/15。补强真实执行单位回归 `exchange-runtime-rerun.log` 15/15：三次真实响应、单 execution_unit_admitted、单 tool_admitted、单作者原话、成功仅1份候选、拒收 call_ids 唯一且全部闭合；真实额度不足在实际 Gateway 拒绝（不新增物理行），重复相同参数的新调用身份不继续收费。补强夹具先错读 canonical block.id（实际 call_id）后修正；不改生产契约。初次全量3911/3909，仅两项真实 Gateway revision 旧 trace 固定2断言冲突；按实际根 grant 验证 consumed/reserved/available，并核原修订范围、原稿、回执、原生ID断言不变。静态初次测试 helper 嵌套超深，提取局部测试 helper 后零警告 compile、Credo strict、module-size、diff-check 通过；最终全量另记。
- 本 checkpoint 仅共享 NativeToolExchange 纵切。JudgmentProtocol 的局部2、ExplorationPolicy 2/8、FactInventory 的重发/分批、计划缺 intent 的按次数降级、实际安全传输重发与逻辑步/attempt、原生新增多步场景仍待同一 CP1c 后续；不宣称全部运行停止策略或模型步身份完成，不代签 CP1c/CP2/CP3/B91/R17/R08。未调用实模。
- 最终全量复验 `mix-check-rerun.log` 3911/3911，ADR 33/33、I-CACHE 通过。此 checkpoint 未做新增原生场景或实模验收，后续 CP1c 原生验证保持独立。

- CP1c A 提交 `76d1548f`，统一工程绑定 `artifacts/slice-verify/task-completion-20261126T065229Z-35572/manifest.json` completed，20 PASS / 1 既有 Gitleaks FAIL，touched=0。

### 12.11 CP1c checkpoint B1：判断及续行共享 N 步反馈政策（2026-11-26）

- 作者确认继续；基线 `76d1548f` clean/ahead11，修改前 scope `artifacts/slice-verify/b91-cp1c-judgment-20261126/scope.json`。独立真实 Gateway + AgentRunServer 反例 `judgment-red.log` 18 tests/2 failures：两次不同拒收后第三次合法纯回复无法到达；grant=2 的下一次准入拒绝未发生而旧局部2直接失败；重复响应反例原先碰巧因2通过。迁后 `judgment-green.log` agent30/30、application117/117；重复无效响应停止、不同反馈继续、实际准入拒绝不计调用，零工具 grant 的纯回复仍可完成；单作者原话、实际响应数、全部 call/response 回执闭合、零新增工具/执行单位。
- 复用 NativeToolExchange 的真实 Execution 归属/有效局部限额、correction_outcome、rejection_signature、feedback_receipt_context；移除 JudgmentProtocol 自己的 @max_attempts，judgment/continuation 共用该路径，保留纯回复、多操作协议与真实探索观察回执，不强塞单工具协议、不新建模块/表/账本。独立有限操作仍取既有有限策略；run-owned 无局部固定2；每次纠错必须先追加真实拒收证据，重复签名停止。Gateway not_admitted 不重发/不计实际调用；未知传输结果暂保守停止，确证安全重发及逻辑步/attempt 身份仍待后续。
- 首轮全量仅1项真实非法 pending ref 的旧业务失败类型回归（`mix-check.log`）：通用 no_progress 错盖具体候选错误。修正为保留 rejection_reason 的原业务类型、末次失败回执 detail.stop_reason 记录 no_progress、retryable=false，日志记录实际停止原因；原测试不改，新增反例明确验停止证据。最终专项 `judgment-terminal-rerun.log` 41/41、零警告 compile、Credo strict、模块尺寸、diff-check 通过。全量复验另记。
- 下一执行点 ExplorationPolicy：移除普通2+续页8这套平行配额，采用同一真实工具授权/消费，保持读取资格、真实页范围/版本与下一页证据，不预授未来页，不以次数或计划长度冒充进展。该项仅核了现生产入口与受影响验收，未修改。FactInventory、传输安全重发、计划缺 intent 按次数降级、CP1c 原生多步验收仍待，不代签 CP1c/CP2/CP3/B91/R17/R08，无实模调用。
- 最终全量复验 `mix-check-rerun.log` 3914/3914，ADR33/33、I-CACHE、零警告 compile、Credo strict、模块尺寸、diff-check 通过。原生及实模未运行。

- CP1c B1 提交 `beb5b2de`，工程绑定 `artifacts/slice-verify/task-completion-20261126T071036Z-39893/manifest.json` completed；20 PASS / 1 历史 Gitleaks FAIL，touched=0。

### 12.12 CP1c checkpoint B2：统一探索读取授权与实际观察进展（2026-11-26）

- 作者确认持续推进。基线 `beb5b2de` clean/ahead12，修改前 scope `artifacts/slice-verify/b91-cp1c-exploration-20261126/scope.json`；上一轮仅新增红测。本次按 UA-01 §6.1 更新 VS-00M 续读额度目标，独立真实 Server 反例 `exploration-red.log` 1/1 失败：grant=3 却在实际2次后关闭。迁后真实 run 3项不同材料/3条准入、零工具余额仍普通回复完成。删除 ExplorationPolicy 普通2+额外8与无消费者 max_steps；Scope 和实际读取共用根 grant 的 remaining_tool_calls 投影，整组实际工具准入仍由原 Server 判定，不改变默认 grant、硬帽或既有采纳权限；机械准备不计真实工具。不以观测数量派生授权；单读返回 receipt 仅按本 task 已成功准入的动作扣减本次投影，不另立账。
- 续页资格与资源独立：有真实额度可新读其他来源，正 offset 仍须与上一实际可见 canonical observation 同工具、同源、精确 next_offset 一致，未来页不能在同批预支；沿原 parser 与覆盖版本纪律。首轮全量5项 B28 失败暴露仅用 raw stage_state 会误拒真实 canonical 历史。修为 raw 观察沿既有 request_observation 投影，Scope 和 Judgment 接收/inline 执行都从 RequestIR.visible_observations 同一叶派生资格；不以仅声明的 scope target 或隐藏历史授信；原 B28 测试不改。专项 `visible-pages-rerun.log` 53/53，新增伪声明无真实页拒绝。保留既有单一上一页资格，不新增跨来源分页调度。
- 真实读取进展：共享 ExplorationPolicy.progress_signature 使用实际观察摘要/事实/来源/版本/覆盖，排除 request/observation/step ID 和 raw query 表达；直接/内联/计划读取共用。复用 Server 原 progress_signatures，对批量所有签名已见时停等，不因换序/新计划 ID 或累计数量增长伪称新进展。不同实际页证据可前进；不把任何新证据自动判作价值或目标达成。新增11页实际读取（明确 grant12）、重排同一只读计划真实 Server 停等反例，`exploration-extra.log` 17/17。真实 Server 3读反例与分页/候选/会话来源专项51/51；手动协议夹具按实际注入准入动作记录消费，不用观察数推账，现 TestAgenticLoopFixtures 原模块迁出至 support 单文件，防 test_helper 超尺寸。没有新增生产模块/表。
- 旧“两次即关闭/只允许分页”断言改为真实 grant 耗尽、来源/坐标与覆盖边界，保留原正文、来源、未读范围、权限、原稿和无写入断言；原生证据 reader 的 Scope 检查改为真实剩余额度与开放状态一致（91/91 JS 单测），不因末页已读强行关闭其他合法读口。第二轮全量只剩 R03 旧 scope map 形状断言，测试明确供给耗尽的 grant/consumed 投影，原稳定目录/作者历史断言保持。最终全量与原生证据另记。
- 本 checkpoint 只签探索机制，不代签 FactInventory、实际传输重发及逻辑步/attempt、缺 intent 降级、CP1c 全部/CP2/CP3/B91/R17/R08。未调用实模。
- 最终全量复验 `mix-check-final.log` 3917/3917，ADR33/33、I-CACHE、零警告 compile、Credo strict、模块尺寸、diff-check 通过。执行既有 b71-first-consumer 原生全章读取确定性场景（不调用实模），证据 `artifacts/slice-verify/b91-cp1c-exploration-20261126/native-01/`，实际结果以工程绑定与代码提交记录为准。

- CP1c B2 提交 `47fd5c27`；原生 b71-first-consumer 20/20、独立 SQLite/16 条实际 WS 核 3 工具准入、4 Provider 派发、terminal reserved=0、工具余量3；工程绑定 `artifacts/slice-verify/task-completion-20261126T075044Z-47547/manifest.json` completed，历史 Gitleaks touched=0。

### 12.13 CP1c checkpoint B3：盘点共享反馈与实际退化分批（2026-11-26）

- 作者确认在已定目标/权限内连续推进，无需逐 checkpoint 征求确认。基线 `47fd5c27` clean/ahead13；修改前 scope `artifacts/slice-verify/b91-cp1c-inventory-20261126/scope.json`。真实 Gateway/Server/盘点 flow 的独立红测 `inventory-red.log` 4 tests/3 failures：不同拒收后第3次合法响应被旧局部2错误拆批；重复无效输出导致6次实际调用；未知传输结果盲重。真实 grant=2 的停等反例旧机制恰好通过。
- 复用 NativeToolExchange 已有 effective_limit/correction_outcome/rejection_signature/feedback_receipt_context/reject_response；run-owned 盘点按真实准入与反馈事实继续，重复停止；真实 not_admitted 不重发/不计本地请求统计，普通未知传输错误保守停止，独立有界操作保留原有限策略。返回局部成功/失败请求统计只作观测，不参与累计消费，根授权仍由既有账本裁决。错误响应在下一次实际请求前关联原 assistant 与结构回执；真实作者原文通过 TurnInteractionService.author_input 显式绑定，原材料中重复作者文字退役；真实 run envelope 保持，无作者的 run 以实际应用 task scope 表达；独立无 run/物理身份的注入回调不造身份。盘点允许类型/提案解析/seed 采纳边界不放宽。旧重复 proposal_buckets 属性退役。模块 ratchet 首次失败后按职责抽出已有请求构造至 `FactInventoryRequest`（查无同责现役实体），现 Service 保留提炼、反馈与提案契约，不新增第二执行框架或表。
- SSE decoder 对真实检测到的低信息熵退化提供结构诊断 details.failure_kind=degenerate_content，分批仅消费此明确事实，不从通用 invalid_response/任意错误/额度/超时推断材料过多。材料可实际二分才缩小范围，终止于不可再分的单条，分批仍过同一真实准入、保留每批原材料范围；成功需要全批校验通过，失败包括已成功批的 Provider 事实仍持久留存，不发布部分候选冒充完整结果。局部统计包含失败父批。未更改既有跨批提案归并及采纳策略。预算停等后的批内局部结果复用/恢复是后续生命周期 checkpoint 核定项，不声称已有部分批恢复。
- 迁后 `inventory-green-rerun.log` 31/31；补强 `inventory-batch.log` 34/34（7项真实运行：多次纠错/重复/额度/未知传输/明确退化成功全批/后半批缺额度/通用无效响应无分批），验证同一 run、原作者原话1份、2份前置拒收及原响应闭合、单工具/执行单位、无越权写入。初次实际拒收绑定失败定位到作者 provenance 缺失，修正后通过；初次 Credo 别名顺序/模块尺寸告警均已修复。最终全量与工程证据另记。
- 本 checkpoint 仅盘点反馈与分批策略，未代签完整 CP1c。后续 C 实际传输安全重发与逻辑模型步/physical attempt 身份、缺 intent 次数降级及原生综合验收；CP2 生命周期、CP3 实模仍待。未调用实模。
- 最终全量 `mix-check.log` 3924/3924、ADR33/33、I-CACHE、warnings-as-errors、Credo strict、module-size、diff-check 通过。未运行本批独立原生场景，CP1c 原生综合验收后续统一执行。

- CP1c B3 提交 `3875931f`；工程绑定 `artifacts/slice-verify/task-completion-20261126T082206Z-53435/manifest.json` completed，历史 Gitleaks touched=0。

### 12.14 CP1c checkpoint C1：安全传输重发与真实物理尝试身份（2026-11-26）

- 基线 `3875931f` clean/ahead14；修改前 scope `artifacts/slice-verify/b91-cp1c-transport-20261126/scope.json`。真实 Server/Gateway/SQLite 先行反例 `transport-red.log` 6 tests/6 failures：实际未派发不能重发、重复无派发无进展未建模、已派发超时缺逻辑身份、已建立安全拒连证明但实际耗尽未停等、独立新请求缺锚、真实响应证据与拒连声明冲突。
- 在现 `Execution` 的真实 Gateway 调用边界复用物理 run/event/output；实际 ordinary run-owned 首次物理 call_ref 为 logical_step_ref，attempt_index=1；同一不可变 RequestIR 安全重发使用新 physical provider_call_ref/provider_run_id、同锚与上一实际 run ref；每次重新准入，维护 source-owned 操作仍服从其专用授权。新语义请求（含真实校验反馈后修正）不继承 transport anchor。逻辑锚与递增 attempt 由现 owner_refs 保存，未增表、框架或根 grant。未使用错误字符串作为事实。
- `ProviderRun.retry_evidence` 统一纯判据：明确 retryable 瞬时类且真实未派发；或默认 SSE transport 确证连接未建立且已经开始本地传输（该尝试仍计实际消费）。chunk/usage/response_received/final/cancel 等真实事实优先，矛盾、未知超时、断流、拒绝准入、非瞬时错误不自动重发。Req stream 禁用 redirect/retry，不在单次物理身份内隐藏 POST 重发；默认 transport 的 econnrefused/nxdomain 在无 wire chunk 时才给结构 proof，注入传输不推断该证明。相同失败事实重复即停止，新的错误文字不构成进展。
- `ProviderRunLog` 原有事务复核根额度、实际 scope、前一物理终态及已持久的 retry evidence、同路由/owner/逻辑身份、连续序号，拒绝分叉重发及缺失结算证明。只在 error_summary 保留必要的安全结构诊断，不持久 raw error/prompt；无迁移第二套台账。直接准入测试夹具按新事实契约补首次逻辑锚，保留原有断言。
- 初次专项 `transport-green.log` agent21/persistence5/application24，50/50；补真实本地拒连、注入 transport 不造 proof、取消后不重发、内存证明未提交时不重发；`transport-confirm.log` 30/30（8个运行反例+22个HTTP），warnings-as-errors/Credo strict/module-size 通过；初次 Credo 复杂度/alias 修正后全绿。全量 `mix-check.log` 3933/3933，ADR33/33，I-CACHE/diff-check 通过。
- C1 不把局部交换次数当作真实物理消费；现累计账本仍为唯一权威。局部 metadata 既有命名/统计与物理尝试口径需继续收敛，plan intent 的按次数降级仍待。未跑新原生/实模，不代签完整 CP1c、CP2、CP3 或 B91/R17/R08。

- CP1c C1 提交 `7cba1122`；全量3933/3933，工程绑定 `artifacts/slice-verify/task-completion-20261126T083344Z-57077/manifest.json` completed，历史 Gitleaks touched=0。

### 12.15 CP1c checkpoint C2a：计划意图安全降级基于真实反馈（2026-11-26）

- 基线 `7cba1122` clean/ahead15；scope `artifacts/slice-verify/b91-cp1c-close-20261126/scope.json`。原机制 `attempt == 1` 会把任意第二份缺键计划直接放行。先行独立反例 `intent-red.log` 3 tests/2 failures：不相关错误后换一份缺键计划、不同缺键计划不能因次数获得安全降级；同一缺键计划通过后无显式应用降级记录。
- 复用 NativeToolExchange 已有实际 RequestIR 与闭合 validation_result；当前操作最新 scope 后原 tool call 的工具名、规范化参数、关联 call_id、结构化 missing_authoring_intent 拒绝证据全部一致才允许安全追加。新计划仍反馈纠正；非法显式意图优先拒绝。不以历史其他操作或调用次数代替证据。既有 inline judgment 不开启独立 plan exchange，缺失可选意图沿原安全追加，但明确标记 safe_append_inline；实际通过回执与应用 meta 记录降级依据，不修改模型正文或伪造模型原因，不扩大写入授权。
- `intent-green.log` 计划/判断专项122/122；`intent-mix-check.log` 全量3934/3934、ADR33/33、I-CACHE；compile warnings-as-errors、Credo strict、module-size、diff-check 均通过。C2a 已解除按次数的意图降级。局部逻辑请求统计字段及其消费者的口径收敛、CP1c 原生综合验收、CP2/CP3 仍待，不签 B91 完整 DoD。未执行新的原生/实模场景。

- CP1c C2a 提交 `b97ff05f`；工程绑定 `artifacts/slice-verify/task-completion-20261126T084244Z-60330/manifest.json` completed。

### 12.16 CP1c checkpoint C2b：真实交付统计与生产步骤归属（2026-11-26）

- 基线 `b97ff05f` clean/ahead16；修改前 scope `artifacts/slice-verify/b91-cp1c-stats-20261126/scope.json`。独立真实运行先行反例 `stats-red.log` 1/1 失败：实际同逻辑请求两次已派发物理尝试，累计真实消费2，旧交付 trace provider_calls=1。另加明确未派发后重发、真实消费1/物理尝试2反例。
- 按 UA-01 §6.1 与 VS-00L §16.7 收口真实交付：既有 ProviderRunLog 物理行查询与同一 occupancy 纯判据移入现 ProviderFactProjection，根消费/占用与交付 step 统计同一次事实读取，不增账本。输出 provider_calls/provider_attempts/provider_reserved/model_steps/tool_calls，明确 execution_count_scope；未确证 logical_step_ref 不补造模型步。AgentFinalizer 在实际 step settlement 后、交付事务前覆盖局部计数（工具次数按同一真实 tool_admitted 事实）；保留现有 canonical/授权/trace/replay 边界。首次专项发现延后交付的真实修订由第三 AgentStep 生成，第四 finalize 只汇总；改为依实际 tool_request_id 关联已提交的 tool_admitted 来源 step，而非末步或旧报告。原4项修订验收继续保留已消费次数及语义断言，补生产步骤作用域与真实物理/逻辑统计；无 logical anchor 的注入夹具如实 nil。
- 专项 `stats-final.log` persistence5/5、application34/34。现大 settlement 测试按真实修订职责拆出 AgentRunRevisionAccountingTest；共享已存在 TestProviderFactFixtures 复用启动、实际 Gateway fixture、真实消费/交付断言，不增生产模块。初次尺寸失败修复后 Credo strict、module-size、warnings-as-errors、diff-check 通过。全量与原生证据另记。
- 本 checkpoint 签真实交付统计的代码和反例，不宣称全部局部 exchange metadata 已清理，不代签 CP1c 原生多步综合验收、CP2/CP3/B91/R17/R08。仍需明确退役剩余局部统计与原生验收；未运行实模。
- 最终全量 `mix-check.log` 3936/3936、ADR33/33、I-CACHE 通过。原生选择既有 `b71-authoring-pending` 确定性真实 Tauri 场景验证交付作用域与实际账本，结果以本次原生绑定与工程门禁为准；不调用实模。

- CP1c C2b 提交 `8c9990c4`；原生 pending 89/89，独立 SQLite、3份持久 Interaction 与23条WS状态对账通过；工程绑定 `artifacts/slice-verify/task-completion-20261126T090339Z-66597/manifest.json` completed。

### 12.17 CP1c checkpoint C2c：退役局部计数传播，受控原生多步反馈（2026-11-26）

- 基线 `8c9990c4` clean/ahead17，修改前 scope `artifacts/slice-verify/b91-cp1c-final-20261126/scope.json`。真实运行与纯计划 meta 独立反例 `metadata-red.log` 15 tests/2 failures：无事实的 plan meta 默认1，错误局部自报99进入运行 stage_state。退役 AgenticNextStepPlanner.with_provider_call_meta（所有10个真实消费者迁 with_plan_meta），移除默认1及相加逻辑；运行 stage_state 不接收局部调用次数，失败继承仅继承实际 canonical 历史，不从旧判断合成 max count。保留确有独立操作、回执、诊断消费者的局部 exchange 请求统计；不再将其描述为 run 累计/实际物理账。未改变真实 grant、tool gate、计划或业务 delta。
- `metadata-green.log` 40/40。首轮全量3938/3934，四项旧断言要求已退役的 plan meta 局部计数；同测试已有实际请求/零派发及根账本断言，保留原判据，迁为字段缺席检查；`multi-fixture.log` 30/30。
- 原生综合场景复用 B71 实际质量发现→局部修订入口、旧目标/原文/采纳/Why/Replay 证据。受控 `B91_NATIVE_MULTI_FEEDBACK=1` 预设同一请求拒连、实际安全重发、两次不同无效参数（空 object / items=[]）后第三次合法响应。只在 test/support 提供刺激，原生 config 在执行前记录案例，验收期待不从观测数反推；既有单次拒收仍是独立有效测试案例。提取现质量修订 fixture 至 SliceVerifyQualityRevision（查重无同责现役模块），避免大 fixture 增长和 Credo 嵌套；真实 Gateway 负责派发、反馈、attempt 身份及根额度。通用 retryExchangeChecks 以预设错误序列核每次严格前缀、实际同调用拒收回执、无新增作者消息及最后合法候选；物理错误不造 assistant。新 fixture 与伪造/漏掉中间回执负例通过：`multi-stimulus-test.log` 5/5、`multi-evidence-final.log` 94/94；compile、Credo strict、module-size、diff-check 通过。
- 最终 `mix-check-final.log` 全量3939/3939；受控真实 Tauri `b71-authoring-revision-tauri-native-b91-cp1c-multi-01/summary.json` 64/64，三次语义响应（两次不同拒收、第三次合法）、四次已派发物理尝试（首次受控拒连、同请求安全重发）、同一 writer 执行步骤、一次工具准入、一个局部修订候选。独立 SQLite/WS/原请求核验 `artifacts/slice-verify/b91-cp1c-final-20261126/native-01/independent-multi-feedback-review.json`（SHA256 `cdc37ca96b433f22befc9543fe82b47e8b8700b34b4bfafe02a08565bbf559e8`）：3 logical refs / 4 attempts / 4 consumed / 0 reserved，原 run grant=8 Provider、3工具、6步，实际4 Provider、1工具、4执行步；11条 child run 状态，持久 Interaction 与 WS 交付统计一致，原稿/范围外字节、作者输入/动作、采纳及 Why/Replay 判据通过。连接拒绝为受控 fixture 刺激，不等于真实外部网络证据；C1 已独立验证真实本地 HTTP 拒连。未调用实模。
- CP1c C2c 提交 `5367f4c9`；工程绑定 `artifacts/slice-verify/task-completion-20261126T092536Z-72817/manifest.json` completed。CP1c 机制验收通过：CP1b 已验唯一准入/结算，CP1c 各实际消费者按有效反馈与进展继续/停止，安全重发保留逻辑步身份，局部计数不作为累计账或跨操作运行事实；实际原生多步综合证据已补齐。不改变原完整 DoD、默认 grant 或既有安全/采纳边界。下一执行点 CP2：核真实轮开始/终止及续轮归属、goal/version 与累计资源、作者后续输入/steer/取消/等待/继续、适用 durable 恢复与 bounded 终态；以既有实体和消费者最小迁移，独立反例先行。CP3 实模、完整 B91/R17/R08 均不代签。

## 13. CP2 生命周期推进

### 13.1 目标版本归属与迟到结果结算（2026-11-26，阶段性实现，未签收）

- 本次接手实际基线 `c4238191` clean/ahead19；核 §12.17 原生独立对账及 CP1c 工程 manifest，保持既有机制验收结论。原 CP2 待办与 DoD 不缩小。
- 独立先行反例：旧目标任务已真实调用一次只读工具，作者 steer 持久化 goal.version=2 后，旧任务直接返回 completed 而未再次准入工具。原实现错误产生 run_completed、新目标未执行（专项先行测试 1/1 失败）。旧目标失效本应由版本事实决定，不依赖下次工具拒绝。
- 复用当前 task owner，普通执行 owner 记目标版本；真实 task 返回与 DOWN 在同一结算入口先归集实际 Provider 消耗，再按取消、目标版本、当前任务结果裁决。移除 tool_scope_stale 特例；过期任务保留已发生历史/消耗，不提交旧候选、推进旧 cursor 或终止新目标。取消后的 worker DOWN 不冒充当前目标执行失败。既有预算、授权、真实 tool gate 不放宽，不增表/框架/兼容入口。补确定性旧完成、旧 worker DOWN、取消后 worker DOWN 三个反例，原角色设计 steer 与订阅生命周期回归仍验。
- 实测目录 `artifacts/slice-verify/b91-cp2-goal-version-20261126/`：`mix-check.log` 全量 3942/3942、ADR33/33、I-CACHE；随后仅调整新增测试的嵌套结构，`goal-final.log` 专项14/14、`credo-final.log` strict 无问题、module-size/diff-check 通过。`static-scan.log` 全量扫描19 pass/2 fail/0 skip，I1/I2/I3/N-NARR/前端/架构及安全依赖检查通过，8 findings/0 touched；历史 Gitleaks 6 项（5 false_positive、1 ProjectGod 历史 accepted_risk），Semgrep 1 项既有 false_positive，task-done-manifest 缺 scope/manifest 为 pending。依据 `artifacts/static-scan/disposition.md`，不重写历史或扩大本批范围。未运行本批真实 Tauri/实模。
- 本次实施前漏执行机器 scope 封存，虽实际接手 HEAD、代码与回归结果可查，但依工程契约 §2.3.1 不追造开始记录、不冒充 task completion；完整扫描非全绿。暂保留未提交 WIP 与日志，不签 CP2 完成；下一实际增量先封存 scope，旧 WIP 如实列入受测环境，不将其倒签为新增量。
- 下一执行点：先核 `run_started`/合法 resume/continue 等持久化事件的真实轮边界及零步/单步/多步与多轮计数，从原 run_id + event sequence 建立真实轮身份，迁现 Provider owner_refs 与步骤/事件消费者，不另建 Round 表；同轮纠错、steer 安全点、订阅/重连、适用 checkpoint 恢复不自动开新轮。再核等待、继续的累计预算与授权来源、过期阶段消息/交付、durable/ bounded 真实边界及既有 UI/Why/Replay。CP3 原生/实模和完整 B91/R17/R08 证据仍待；具体依赖解除后按 NEXT 优先回 R17，再回 R08。

### 13.2 运行轮边界及真实模型交互归属（2026-11-26，阶段性实现）

- 实际接手 `c4238191` ahead19，§13.1 五个未提交文件如实保留为 baseline WIP。本增量修改前封存 `artifacts/slice-verify/b91-cp2-round-20261126/scope.json`，不倒签上一增量。先行独立真实 Gateway/SQLite 反例 `round-red.log` 1/1 失败：等待作者再继续的两轮三次实际模型请求无轮归属。
- 复用 AgentEvent 的 run_id + start event sequence 标识一轮；启动、作者合法恢复/预算继续才开轮，真实等待/暂停/完成/取消/失败结束当前开放轮，恢复观察事件不冒充新轮。零模型步也可闭轮。实际工具/执行单位事件绑定轮锚，ProviderActivityProjector 由当前事件前缀派生 owner_refs.round_start_sequence；真实派发准入前比对已持久轮锚与内存当前边界，不以局部计数或任意字符串推断轮。维护摘要复用同一归属入口，既有安全重发保持逻辑身份及轮归属。复用现事件事务、物理账本与活动摘要，未建 Round 表、新框架、新额度或兼容账本。
- 状态快照保存至最近轮边界的完整非 stream 前缀，不能只写边界而让重连 cursor 跳过先前 plan_adjusted；补 1 项投影反例。初次全量发现 B31 Channel 测试仅释放旧目标 worker，旧目标已正确失效并触发新任务后夹具仍永久阻塞；修正夹具只阻塞 v1，并明确断言两次 steer 后 v3 实际重新规划及终态完成，不放宽运行时语义或清理超时。轮边界解析的 Credo 复杂度按解析职责拆开；尺寸超限改为复用既有 ProviderActivityProjector 承载轮准入归属核验。
- 专项证据 `round-green.log` 28/28、`round-confirm.log` 39/39：同一 run 两轮逻辑步分别 2/1，累计 Provider grant/consumed=3/3；零调用轮、未持久轮禁止派发、传输重发同轮、维护摘要原有场景通过。后续新增快照前缀与修复的 Channel 测试均专项验证；最终 `mix-check-final.log` 全量 3946/3946、ADR33/33、I-CACHE；compile warnings-as-errors、Credo strict、module-size、diff-check、next-task-check 通过。实现提交 `a87eb8ab`；本增量完整工程绑定 `artifacts/slice-verify/task-completion-20261126T095210Z-83548/manifest.json` completed（14 个 scope 内变更路径；原 baseline WIP 五个文件完整记录，不倒签其 task completion）。全量静态扫描按既有处置通过：Gitleaks 5 个历史误报与 1 个 ProjectGod 已接受历史风险、Semgrep 1 个既有误报，均保留原处置；没有更改安全规则。提交时既有 lefthook 配置缺失提示不影响已独立运行的工程检查。此次未运行真实 Tauri 与实模，未签 CP2 整体、CP3、B91/R17/R08。
- 下一执行点：按原契约核 bounded runtime lost 终止与 durable checkpoint 恢复的轮边界、真实授权继续/预算扩展来源与已完成效果不重复；检查迟到阶段事件的版本归属，基于真实 Provider/AgentEvent 归属派生各轮步骤数及同步现 UI/Why/Replay 消费者。保持累计预算及原验收，不扩大 B89/B77/B50。

### 13.3 异常终止与离线恢复原子性（2026-11-26，阶段性实现）

- 实际基线 `84a80d6e` clean/ahead21；修改前封存 `artifacts/slice-verify/b91-cp2-recovery-20261126/scope.json`。先行反例 `bounded-red.log`、`durable-restart-red.log`、`offline-red.log` 各 1/1 失败：bounded 终态事件写入失败不在同一事务；durable owner 异常退出后使用旧 init 参数重跑已完成执行单位 A；offline recovery event 写入失败抛异常而先前状态写入未纳入事务。
- bounded 的条件终态、真实 Provider 累计消费与开放轮关闭事实在原 AgentRunLog immediate 事务中一并提交；应用层仅在成功后记录 JSONL 诊断。写入失败保留原状态、轮与占用，重试可一次收口。持久事件形状由现 AgentEventRecord 投影，复用 AgentEvent.round_payload。
- bounded/durable 均禁止 Supervisor 按旧 init 参数自动重建。durable 异常失去 owner 后，复用已存在 checkpoint 恢复入口核版本和账本；本增量证明已完成步骤、累计执行单位与真实效果不被自动重做。未扩大到无核验的跨进程继续执行。
- 离线恢复在原 AgentRunLog 事务内重新核实 runtime 缺失、真实 run/work/session/task 绑定、版本与资源账；原 run 和 LongRunTask 持久消费及 checkpoint 消费同源，保留 cursor、已完成 refs、reservations。开放轮先由实际 awaiting_author 结束；既有 run_resumed 仅为 checkpoint 恢复通知，不能开新轮。按已持久最大 sequence 追加（允许 stream 过滤造成的间隙），重复同事实恢复复用最近已提交通知；失败整批回滚。恢复编排从 AgentRunService 收敛至 AgentRunRecovery（查重无同责模块）；双向 run/事件投影复用 AgentRunPersistence，退役重复 stringify，runtime_live 的持久事实保持 JSON boolean。没有引入第二套运行时、历史或资源账。
- 专项 `bounded-green.log` 19/19、`durable-restart-green.log` 25/25、`offline-green.log` 94/94；其后按职责拆分，compile warnings-as-errors、Credo strict、module-size、diff-check、next-task-check 通过。最终 `mix-check-final.log` 全量 3948/3948、ADR33/33、I-CACHE 通过；实现提交 `44ec2580`，本增量 scope 工程绑定 `artifacts/slice-verify/task-completion-20261126T100932Z-88234/manifest.json` completed，并通过 `task_done_check.mjs --manifest` 独立核验。完整静态扫描20 pass/1 fail/0 skip，7 项既有发现（0 touched）：Gitleaks 5 项历史误报、1 项 ProjectGod 历史 accepted_risk，Semgrep 1 项既有误报，保持原处置，不改安全规则。Hex audit 返回 No vulnerabilities found 且原门禁通过，但公告仓库远程更新遇 HTTP/2 framing 错误，不能证明公告库最新。提交时既有 lefthook 配置缺失提示；工程检查已独立运行。完整原生 Tauri 与实模未运行，不签 CP2/CP3/B91 整体。
- 未闭环：live reconnect 的运行态快照与 event sequence 必须由当前 Server owner 裁决，现 live 恢复仍存在外部写状态/事件的竞争风险；下一增量优先收口此事实归属，再核迟到阶段消息、授权继续与恢复的剩余消费者、逐轮模型步统计及真实 UI/Why/Replay。保持原 DoD 和 B87 优先返回路径。

### 13.4 live 恢复、过期停等与阶段消息所有权（2026-11-26，阶段性实现）

- 实际基线 `c39dd702` clean/ahead23；修改前封存 `artifacts/slice-verify/b91-cp2-live-owner-20261126/scope.json`。先行独立 `live-owner-red.log` 2/2 失败：恢复事件未进入真实 Server 序列、恢复通知写入失败不具备原子性；`stale-grant-red.log` 1/1 失败：过期停等仍保留旧交付/预算选择。
- AgentRunService 只定位真实 runtime owner；live 恢复进入 AgentRunServer 同一串行命令序列，核当前真实版本、绑定及资源账，用原 snapshot/AgentRunLog 事务提交状态、事件、checkpoint，成功后推进 owner 内存与发布。重连通知不是新执行轮；相同事实重复观察复用最近通知，不重置 grant、消费、reservations、cursor 或目标。过期且在执行中时复用 pause_requested/pausing 的真实安全点机制，暂态 recovery_hold 只表达待完成的恢复停等；取消优先、禁止新准入与未完成安全点的续行，收到旧任务结果只保留真实 canonical/消费。安全点才提交 awaiting_author 和旧轮结束事实；若事务失败保持未完成停等，不假称恢复。已有普通步骤和维护的 interrupt 收尾共用同一逻辑。
- 过期停等由真实 awaiting_author 事件的 stale_resume 原因区分旧预算停等，清除当前旧交付，拒绝沿过期计划继续扩额；显式作者新方向通过原 steer 入口更新 goal.version、清理旧失败原因并开始合法新轮，保留累计资源。live/offline 共享原恢复资格与文案，按纯职责抽出 AgentRunRecoveryPolicy（查重无等价独立模块），未增加第二个状态机、表、资源账或执行入口。
- 现 AgentEventPublisher 为普通步骤与维护任务创建实际 worker PID/goal.version/step/round 的阶段消息归属；Server 只接受当前执行 owner 的投影，不把迟到旧目标投影记为新目标活动；已入账 Provider、真实工具准入与 canonical 历史不改写。维护无业务 step 不借用上一业务步骤。过期安全点与取消期间的当前 owner 投影不作为作者可见新进展。
- `live-owner-green.log` 74/74、`active-hold.log` 9/9、`owner-confirm.log` 90/90、`owner-final.log` 16/16；真实 Server/SQLite 反例含正常重连后续轮、重复观察、恢复事务拒写、执行中发现过期、拒绝迟到准入及旧完成、合法新方向清理过期原因并续轮、旧目标与新目标阶段投影归属。compile warnings-as-errors、Credo strict、module-size、diff-check 通过；最终全量与本 scope 工程验证另核。不代签 CP2/CP3/B91 完整 DoD。
- 全量 `mix-check-final.log` 3951/3951、ADR33/33、I-CACHE 通过；实现提交 `e6b79bdf`，scope 工程绑定 `artifacts/slice-verify/task-completion-20261126T102608Z-92808/manifest.json` completed，`task_done_check.mjs --manifest` 独立核验通过。静态扫描20 pass/1 fail/0 skip，7 项历史发现、touched=0（Gitleaks 5 误报、1 ProjectGod 历史 accepted_risk；Semgrep 1 既有误报）；保持既有处置，不修改安全规则。Hex audit 无已知漏洞；提交时仍有既有 lefthook 配置缺失提示，工程检查已独立执行。未进行本增量真实 Tauri/实模验收，未 push，不签 CP2/CP3/B91 整体。
- 下一执行点：核现作者输入/预算继续、问题答复与适用 durable 恢复剩余消费者的授权来源和真实资源占用；从现 Provider/AgentEvent 派生每轮模型逻辑步/实际尝试/工具与执行单位统计，迁移现 UI/Why/Replay，再按原 CP2/CP3 场景验收。保持 B87 R17/R08 优先返回路径，不扩大 B77/B89/B50。

### 13.5 作者续轮事务与问题答复真实状态（2026-11-26，阶段性实现）

- 实际基线 `54523ab8` clean/ahead25；修改前封存 `artifacts/slice-verify/b91-cp2-authorization-20261126/scope.json`。独立故障注入：`author-transition-red.log` 三种预算续行均错误返回成功（4 tests / 3 failures）；`steer-red.log` 1/1 失败（拒绝 goal_version=2 持久更新仍生成 v2 输入回执）；`question-resume-red.log` 答复事务提交前后真实快照不一致（2 tests / 1 failure，暂停恢复故障注入通过）；`stale-question-red.log` 1/1 失败（live stale 的旧问题动作仍 enabled）。
- 复用 TurnInteractionService、AgentRunPersistence、AgentRunLog 的实际事务边界：Server staged author transition 只在输入受理、状态、预算、轮开始、run/checkpoint/事件事务提交成功后推进 live 内存、发布回执及调度；失败保持原 run/plan/cursor/累计 grant/事件和作者输入记录，重复已受理 steer 返回原回执且不重新续轮。普通 resume、标准/单步/选步预算继续走同一提交边界；预算政策/硬帽和真实占用判定不变，未建新账本、表、流程。
- 答复复用现 AuthorQuestionRepo.answer 原事务与幂等回执，snapshot 必须使用已 staged 的 next.run 而非改向前的停等 run，独立观察实际事务返回且尚未下一 worker 的 DB 状态/phase/checkpoint/消费。stale_waiting 共享既有最新 awaiting_author 原因，旧问题保持原身份、原文、已提交历史与 runtime_live 真值，但新答复动作不可用、未受理请求拒绝；已受理回执不因此失效。预算模式展示/回执描述与 grant label 归 AgentRunRecoveryPolicy，删除重复 label；steer grant done 诊断只在已提交事件发布时记录。
- 专项 `author-transition-green.log` 79/79；`author-transition-confirm.log` 81/81；`author-transition-final.log` 104/104（含真实 SQLite、回执、预算、暂停恢复、问题答复、Channel）；compile warnings-as-errors、Credo strict、module-size、diff-check 通过。最终 `mix-check-final.log` 3956/3956、ADR33/33、I-CACHE 通过；实现提交 `527e747a`，本增量 scope 工程绑定 `artifacts/slice-verify/task-completion-20261126T104027Z-97100/manifest.json` completed，独立 `task_done_check.mjs --manifest` 核验通过。全量静态扫描20 pass/1 fail/0 skip，7 项既有发现、touched=0（Gitleaks 5 误报、1 ProjectGod 历史 accepted_risk；Semgrep 1 既有误报），沿原处置，不改安全规则。Hex audit 返回 No vulnerabilities found，但远程公告库更新 HTTP/2 framing 错误，不能证明库最新；提交时仍有既有 lefthook 配置缺失提示，工程检查已独立执行。本批未运行真实 Tauri/实模，不代签 CP2/CP3/B91 完整 DoD。
- 剩余：产品预算动作与其当时可见的具体停等轮/授权来源的绑定及跨轮重传独立核定（本批仅证明事务/当前状态，不宣称历史卡片防重完整）；适用 durable 继续执行剩余消费者；逐轮模型逻辑步、实际尝试、工具与执行单位从已有 Provider/AgentEvent 事实派生，迁 UI/Why/Replay。按确证依赖优先返回 B87 R17/R08，不扩大 B77/B89/B50。

### 13.6 跨轮预算授权与原子受理回执（2026-11-26，阶段性实现）

- 实际基线 `e86484ca` clean/ahead27；修改前封存 `artifacts/slice-verify/b91-cp2-budget-binding-20261126/scope.json`。真实 Channel/Server/SQLite 独立红测 `budget-binding-red.log` 1/1 失败：实际工具容量准入拒绝导致连续两次零执行单位停等，旧动作身份完全相同，第二轮合法授权与旧重传不可区分。
- 原预算动作身份迁移至 run_id + 已有真实 round start event sequence + action type，保留现 AuthorActionInput 契约。动作必须来自当前 Server 的已交付决策面、当前已停止轮和真实作用域，完整身份严格匹配；拒绝旧轮未受理动作与伪造身份。现标准/选步/单步模式只由合法作者动作内部派生，删除裸模式公开入口、Channel 重复解析及该动作的本地幂等回退；不引入兼容入口、新表或第二套账本。
- 复用 ActionIdempotencyLedger 完整语义摘要、AuthorActionReceiptRepo 严格插入及 §13.5 作者续行事务。receipt、grant、实际新轮开始事件、run/checkpoint 共同提交，事件 refs 指向实际 receipt，payload 保存来源轮与作者动作引用。受理失败不发成功、不启动新轮；同身份同语义重复返回原 receipt 并投影当前实际 run 状态，不把旧授权当本轮授权；异语义拒绝，重连/两个连接并发仍仅一次。Same-run receipt 按实际 budget_expanded 绑定核验，不假设原 Run 是由此次作者动作创建的 child。
- `budget-binding-green.log` 应用83/83、Web3/3；`budget-receipt-confirm.log` 15/15，扩充真实 Channel 反例覆盖 receipt SQL 拒写、旧未受理动作、异 payload、重连回执及双连接竞争，三轮零单位的实际资源累积与2条回执/3个轮开始一一对应。原选步事务反例迁为真实可见选项（单步选2、选步有多个剩余步骤），保留失败回滚与完成/停等断言。最终 `mix-check-final.log` 3957/3957（Application1837、Web199）、ADR33/33、I-CACHE；compile warnings-as-errors、Credo strict、module-size、diff-check、next-task-check 均通过。独立全树 `static-scan-inventory.log`（`TASK_DONE_CHECK_PURPOSE=whole-tree-inventory bash scripts/ai_static_scan.sh --top 10`）退出0，20 pass/1 fail/0 skip，7项既有发现、touched=0（Gitleaks 5误报、1 ProjectGod 历史 accepted_risk，Semgrep 1既有误报），未调整检测规则；Hex audit 本次未报漏洞。独立全树盘点不构成任务门禁完成证据。
- 本增量任务级门禁尚未完成：`task-completion-20261126T105326Z-1386/failure.json` 保存 `execution_not_completed`，原因是 Channel 变更要求显式原生 UI slice。核定直接相关现有场景 `agentic-loop-budget-deviation-replan`，已有外部 Playwright 驱动及原生 verifier 声明，但未找到匹配的原生 AX/CGEvent driver/runner 编排；旧 2026-10-21 Tauri 证据既非本次 scope 也不可补绑定。下一步复用现 native UI driver/wait/evidence 公共组件补齐该场景真实预算选择与同 run 续行原生验收，实际执行前绑定当前源码，完成 task_done；不借无关场景或改门禁代签。本批保留12文件 WIP、HEAD `e86484ca`，未提交/推送；不标记 CP2 或 CP3 完成。
- 后续：适用 durable 继续执行边界核定；真实 Provider/AgentEvent 逐轮统计及 UI/Why/Replay 迁移、原 CP2/CP3 原生/实模验收；按实际依赖恢复 B87 R17/R08，不扩大任务。

### 13.7 D5 原生预算选择验收（§13.6 同一 scope，阶段性记录）

- 沿原 `agentic-loop-budget-deviation-replan` 输入及判据，复用现 NativeScenarioHarness、transport、SQLite 与 task_done 执行绑定。未新增产品入口或测试模式。native-01 实际 AX toggle 为 AXCheckBox，修驱动定位；native-02 原输入被确定性替身单角色分支截获，先补 canonical 红测 `d5-fixture-red.log`，只调整 test/support 复用既有复合计划判定和 native plan 响应；首次回归暴露 helper 命名冲突，修正后 `d5-fixture-confirm.log` 112/112。
- native-03 完成真实界面一步约束、选择 outline/prose 两步、授权回执、同 run 继续、下一停等与大纲采纳。独立核验 12/14：原生采纳操作绑定真实 child 卡片而聚合 checkpoint 同时展示同 artifact；核验应精确关联原始 offer、checkpoint 的同 artifact/trace、实际采纳回执和已持久效果。旧 D5 禁止授权前工具执行，不禁止授权后两项获准工具；按实际日志时序、scope、child turn、工具名核验。保留前三批失败原件。新增核验正反例，不用旧证据改判，需以新绑定实际执行复验。
- native-04 实际 `agentic-loop-budget-deviation-replan-tauri-native-b91-budget-native-04/summary.json` 14/14；原生 start/finish/binding 全通过。一个 bounded run，轮锚 1→19，选步 plot_outline/prose_writing，真实 receipt 与轮开始事务关联；执行单位3、Provider calls3、tool calls2、普通 steps5、replans0；真实大纲采纳效果核定。独立核验 6/6。最终全量 3958/3958（Agent633/Application1837/Web199），ADR33/33、I-CACHE、compile warnings-as-errors、Credo strict、module-size、diff-check、next-task-check 通过。
- 完整工程 `artifacts/slice-verify/task-completion-20261126T111321Z-9006/manifest.json` completed，`task_done_check.mjs --manifest` 独立通过；本增量19文件提交 `7a44143c`，静态扫描20 pass/1 fail/0 skip，7项历史发现（Gitleaks 5误报、1 ProjectGod 历史 accepted_risk；Semgrep 1误报），沿原处置；Hex audit 返回 No vulnerabilities found，但远程公告仓库 HTTP/2 framing 更新异常，不能证明最新；既有 lefthook 配置缺失提示，工程检查已独立执行。未 push，未运行真实外部模型，不签 CP2/CP3/B91 全部 DoD。
- 依 B87 §36 与本任务 §10.1，WR01 原 bounded 链的两次硬顶、统一物理准入/结算、真实轮锚与累计预算、反馈继续及 bounded lost 终态均有必要机制证据（§12.17、§13.2–13.7）。具备恢复 R17 原 WR01 有限前向实模终局/受影响安全补证的条件；不等无直接依赖的逐轮 UI 统计或 durable 跨进程继续。若真实复验发现新的确证运行阻塞，再回其原 owner。B91 保持 doing、CP2 未签收，剩余任务原地保留；不改 WR01/R08 旧失败或代签 R17。

### 13.8 WR01 真终局与正文流式投影观察（2026-11-26，非新实现）

- B87 §36.4 原 WR01 真实原生14/14，11/33实际 Provider消耗与终态checkpoint一致、reserved0，Why与重开只读；外部验收等待依据真实进展而非固定360s，生产未改变。R17 原范围独立签收，B91 整项/CP2/CP3 不代签。
- 原件 `artifacts/slice-verify/b87-r17-progress-wait-20261126/independent-author-surface-review-01.json` SHA256 `3635da6059129a8b56ee10729f7c5ef4138a93aaea6dbf0edb8b10e0f3f96ea8`。真实序号286/293分别归属两个不同 Writer ProviderCall，均返回同一正文689字符；初次完成页面预览拼接两份、生成中标签仍在，另有单份正确候选；重开后只见单份候选。源 `frontend/src/lib/agentRunTimeline.ts` agentRunProseStream 将全部 author_content_delta按序join，终态仅控制active；`WorkspaceChat.tsx` 按非空文本保留预览。适用现 CP2 运行事实与 UI/Why/Replay 消费迁移，待用真实调用/attempt/goal/round与最终交付事实核定预览身份、重试/重规划切换及终态退场，不以正文文本判重、不删除审计原件、不重造状态源；独立先行反例、真实入口回验，未修、未扩大本轮。

### 13.9 收敛后运行控制承重链复验（2026-12-07，作者同意开工；局部通过）

来源：R19 第10轮真实取消 FAIL，Git `e16f0584` 引入的同步 GenServer 模型执行与控制命令共用处理循环。底层取消能力已有，设计归 [VS-00L §20.8.7](../../docs/design/contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md)，实际证据见 [R19](B87-model-interaction-request-projection/R19.md) 最新记录。不改原 B91 DoD、历史 FAIL 与预算政策。

已实现唯一 AuthoringAgent owner、单 linked/monitored Task、每次执行专属 token、真实退出后才决策终态/续行；取消与 steer 共享 owner 命令序，steer 先持久作者新输入后中断旧执行、同 Run 续行；整理采用由 owner 与真实命令排序，复用现前缀事务。复用已有事件序号/回拉，移除独立同步测试路径。短本地工具组暂留 owner，不新建通用工具调度器。

独立判据：长模型执行期间控制/查询/回放可受理；取消闭合才为 cancelled；旧目标未接纳工具不执行、已发生真实交换及整理保留；steer 不换 Run；异常退出真实失败并释放资源，正常连续创作不回归。现实际 Tauri Splash 已证明取消、取消后同会话续行、运行中 steer 同 Run 续行。Provider HTTP/Execution 42/42、前端80/80、strict compile/架构通过；已写受控异步入口测试，但无获准测试 DB，未执行应用集成。运行中重连、Task 异常退出/竞态等仍欠独立实证，B91 整项仍 doing。

**2026-12-07 续验：** R19 最新记录已经补足真实 Provider `connection_refused` → failed（保留原输入、无虚假结果）→ 正常端点冷重启后同一会话真实续行的独立证据。运行中重订阅尚未完成，不以普通冷恢复代签。新发现外层启动 Job 超时后 Phoenix/Tauri 进程组孤儿的实际反例（已回收），与 BEAM 内 Task 生命周期区分，不新增 B91 产品调度框架。具体 run/时间/收尾证据见 R19；应用集成、Task 异常/owner 退出及竞态仍待验证，B91 整体 doing。

**2026-12-07 执行中关闭 App 续验：** R19 最新实窗证据：真实长模型调用中直接关窗，现正常启动脚本自然 exit0、产品所属资源及连接释放；真实 Task DOWN reason=shutdown，Run `run_mxd22jes_5h8` 实际持久 failed、runtime_live=false，作者原话及已完成交换/原15条整理保留，正常冷重启后同一会话新指令 completed。新发现退出原因语义缺陷：将实际 App 关闭误显示成模型连接故障；应核定真实退出原因、终态与呈现边界，不通过兼容/冗余兜底修复，不修改既有历史。此次有序关窗证据补足一个实际 Task shutdown 路径，不代签任意 owner 异常、强杀、重订阅、控制/整理竞争、完整 DB 集成或 B91 整体；未改生产代码。

**2026-12-07 退出原因表达修复：** 按作者确认的创作语境要求，复用现 Presenter 及 WORKBENCH，以实际终止原因派生系统文案，区别主动停止、真实中断、模型服务故障、超时、等待结束；不把 shutdown 强行定性为作者关窗，不新建状态或终止框架。系统失败/停止记录标为「创作提示」，控制未确认送达不冒充已成功。规范归 [47 §7.10](../../docs/design/ui/47-ui-copy-guidelines.md)，具体实现与证据见 R19 最新记录。后端5项定向纯测试与前端84项通过，真实连接失败新文案及标签实窗通过；新 shutdown 文案尚未命中实窗活动中退出，不代签。继续保留 B91 独立目标与原未验收范围，不扩大为全产品文案重做。

### 13.10 前后端业务事实交付与消费收敛

**2026-12-07 作者同意方案 C，并要求方案规划与实施同步删除旧逻辑。** 来源为 R19 运行中重订阅核查：历史读取早于加入订阅时可能错过完成提交；同 scope 重新打开清空局部运行态但 effect 不重订阅；旧 WorkspaceRuntimeState 与当前工作台消费者分裂。设计权威见 [07 §2.6](../../docs/design/07-workbench-ui-contract.md#26-业务事实的交付与消费2026-12-07作者同意方案-c)、[04 §3.3](../../docs/design/tech-stack/04-frontend.md#33-server-state-vs-ui-state-分离)；依据 ADR-0037 的当前单主 Agent，拒绝恢复旧叠层。此段是唯一执行落点，R19 仅引用验收，不新增批次或并行台账。

开工 7 问：
1. **Contract**：当前 WorkSessionService snapshot/transcript、已提交 Interaction / adoption、AgentRunState/AgentEvent 及真实 work/session/run/submission/artifact 身份；统一订阅成立后读取、提交通知失效与实时 owner 消费。既有 TanStack Query + Zustand。
2. **Invariant**：作者无论何时进入、离开、返回或发生重连，都能观察到当前 scope 已提交事实与真实活跃状态；不漏/不重复/不串台，不错误授予可控制或采纳能力，不自动重放创作。
3. **Boundary**：WorkspaceChat、sessions/socket/query 缓存、WorkspaceChannel、现 WorkSessionService 与必要 AuthoringAgent 状态发布、UICards/StructurePanel/ReadingMode 真消费者。保持 RequestIR、Provider、业务采纳事务及数据库结构，不重做视觉 UI、不复活旧体系。
4. **Consumer**：真实 Tauri 的创作工作台、作品档案及阅读模式；现有有效只读历史及作者动作入口。
5. **Proof**：独立验证提交在订阅前、读期间、读后和断线期间的真实结果；分页/重复通知/同 scope 打开/切换时不丢、不重、不串；进行中恢复、steer/停止和终态交接；作品级采纳刷新和阅读正确性。定向纯测试验证真实消费者与 Query/Channel 边界；完整验收需真实桌面证据。无 DB 创建授权不运行建库测试。
6. **Acceptance Driver**：当前 App.tsx→WorkspaceChat/ReadingMode 原生窗口，经已存在 WebCodex 原生控制或人工操作，不新增验收专用产品逻辑；截图与实际持久/运行事实关联，不用浏览器验收代签。
7. **Exploration**：不物化新的作品要素，不修改模型材料/工具目录，不适用。

| Checkpoint | 交付与必须同步退役的现实现 | 完成判据 |
|---|---|---|
| S0 旧状态资产收敛 | 把现役阅读标题/可用状态的必要派生放回 readingProjection / ReadingMode；删除 workspaceRuntimeState.ts、无消费者 LongRunState/setLongRun、专属旧展示键与现役引用；保留真实原文及阅读空/失败区分 | 无旧模块或长任务状态消费者，现阅读有效测试/构建通过 |
| S1 持久事实纵切 | 以当前作用域订阅为入口，使用现 session 快照和分页 Query；作品待采纳从同源投影派生；提交通知失效读取。删 WorkspaceChat 的 messages/transcriptPage/pendingAdoptions 服务端局部副本、mergeTurnResult 双写、旧预读后覆盖及翻页拼接副本；本地作者草稿/Outbox 仍是真实未提交输入，正式历史只读持久事实 | 初次打开/同会话返回/断线期间完成、读期间提交及分页更新无遗漏；重复通知不重放或复制造作；记录/待采纳一致 |
| S2 实时状态与作用域 | 统一 work/session 选择与连接就绪、owner 快照和当前实时状态/事件消费；复用已有 sequence/owner 查询，明确 nil 与未知、迟到与终态。删除旧 run 清空/重订阅旁路、失效事件 replay 分支、重复 activeWork/session 等服务端 DTO 状态与无用 store 字段；无凭据的旧送达/恢复语义一并退役 | 真实运行中离开/回来、重连、停止/补充、已完成无 owner、旧 scope 迟到及重复事件不出错；连接未完成时不误发新 Run |
| S3 全部真实消费者迁移 | 作品列表、搜索、目录/档案/阅读同一选定作品和 Query key；采纳/放弃以持久裁决和可用动作消费，通知只刷新实际所属事实；删除已替代查询/旧 action 合并、重复选择、已失效 helper、专属测试及当前文档引用。核当前工作台结构与文案，不新做无关功能 | 采纳/放弃、查历史/搜索、切换作品、阅读均使用同一真实归属和当前裁决；旧路径没有生产消费者 |
| S4 真实桌面验收/收尾 | 以所有上述不变量为终验，不按删行数/测试数验收；审查新旧逻辑无双轨、更新设计索引、直接测试与原 R19/B91 证据；按可 review 粒度提交经验证的变更 | S0–S3 业务目标与原 B91/R19 待证边界分别签收；明确未证项和资源归属，不宣称全部通过 |

S0 是前置退役检查点，不代替 S1–S4。不得为兼容旧测试保留旧路径；已确认仍需的业务能力必须迁移，不能通过删除验收而取消义务。上一轮实际长分析意外产生一个待采纳候选，未采纳，保留真实结果；不为本次治理删除原测试历史或正式作品。当前状态：doing，实施证据追加于本节。

**S0 实施记录：** 退役旧 416 行 workspaceRuntimeState.ts、LongRunState/setLongRun 和 WORKSPACE_RUNTIME 专属展示键；实际阅读消费者迁移至现有 readingProjection/ReadingMode Query，不从作者书名推断系统状态，读取失败/未读到与真实空作品明确区分。局部证据：前端 typecheck、lint、11 文件 85/85、build 通过（仍有原有 Vite 体积/动态导入/插件耗时警告）；生产代码引用查重无旧状态模块/长任务字段。旧实窗证据保留历史性质，不代签当前完整业务验收。S1–S4 仍待实施/验收；不新增 DB/worktree，不修改作者历史。

**S0 正常路径实窗补证：** 当前源码 Tauri 启动，进入真实 B94 验收作品阅读模式，原生 AX 树可见作品标题、目录及第03章正文入口，截图 SHA256 `db088b94ab3baf95e6d1fef30371566db583d04f65ea6d848d5d8e6e5dfba587`。无模型请求；主动 TERM 已核实的 launcher47795 后三组及临时配置、WAL/SHM 收回，原 Splash 保留。正常阅读实窗通过；离线/失败态仍待核，不代签 S4。

**S1 实施记录（2026-12-07，代码及局部机制通过，真实发送/刷新与分页入口已验）：**

- 后端：原 `resume` HTTP 路径仅返回 active_session 选择（退役 WorkSessionService.resume 及重复全量快照序列化）；现 `show` 提供选定会话的分页首屏、历史搜索坐标与当前待采纳事实。WorkSessionRepo.session_view 使用同一读事务读取当前会话页及采纳投影。旧历史定位的前端独立覆盖路径删除。作品级订阅收到实际已提交 author input/result/adoption 后发 `session_facts_changed`（kind、适用 session_id），不再向前端推送 `turn_result` / `action_result` 作为独立历史写入来源；内部应用层 TurnResult 仍承载真实持久结果并通知 Channel。未落盘失败沿实际 AgentEvent 系统提示表达，不假装历史已提交。
- 前端：现 sessions.ts 的 scoped Infinite Query 是历史与待采纳的唯一服务端缓存消费入口。注册订阅先于读取；join 后将旧查询失效再开放当前 scope 读取；通知取消正在进行的旧读取并重新读取，分页沿实际 before_id 重算。以真实 interaction 行身份展示。删除 messages、transcriptPage、pendingAdoptions 的局部服务端副本及 mergeTurnResult、prependTranscriptMessages、snapshotPendingAdoptions、messageRenderKey.ts 和旧 helper 专属断言；不保留实时/HTTP 双轨拼接。会话/搜索选择只改变查询 scope；作品/会话各自保留未发送草稿，匹配已提交输入回执后才清空对应原草稿和已确认送达的 Outbox 项，不因模型未完成保留已确认发送的 Outbox。未确认输入不写入正式历史，不自动重派。
- S1 所需 S2 前置：joined connection 绑定 work/session；未知运行状态不授予发送新创作的权限，现 AgentRunState 帧明确 state=null 与查询失败不同；同一 owner 的实际状态变更采用 state_sequence（独立于只在 emit_event 时分配的事件序号，因为 start_execution 等真实状态发布没有新 AgentEvent），不以时间戳/前端到达顺序倒推。运行中重订阅完整时序、迟到旧 replay、active owner 唯一性及命令竞态仍归 S2 核定，不能因基础接线完成而签 PASS。作品列表/activeWork 与 context、采纳动作授权和跨 scope 消费仍归 S3，不声称全部状态源已迁移。
- 验证：后端 strict compile、xref 零循环、arch_check、git diff --check 通过。前端 typecheck、lint、11 文件86/86、build 通过；以现真实 TanStack Query observer 测未订阅不读取、重入读取已完成事实、初次 fetch 中收到提交通知取消并重读、分页随刷新重算（非新的测试框架）。旧 Channel/Service/Controller 测试迁移至现接口和已提交结果核对，但无另行建库授权未运行，不代签。Vite 原体积/动态导入/插件耗时警告保留。
- 实窗：`run_mxd7tq06_3`，同一 B94 会话，seq226–229。真实原生发送只读短请求，11:57:11.566944Z 权威 show（作者输入已提交），11:57:11.584070Z Provider 开始，11:57:27.497422Z 完成（15.914s），11:57:27.558104Z 再次 show。停机前只读核对该 run completed，真实 Interaction 恰为一条作者原话及一条正式回复，pending=0，作品既有待采纳数仍1。AX 树观测完成后回复和停止按钮消失；该回复文字在既有历史也出现过，因此以本轮实际 show/持久行联合核对，不凭相同文字证明消息身份。截图 SHA256 `28d36c6ad25ed008b61208a959ceac9a73908e174c411938b8804f5cfcb19b3c`。真实点击加载更早消息，11:58:21.531198Z transcript_page 成功返回30条、有更早页，证明实际入口与分页请求；长历史 AX 截断，未独立验证界面60条完整顺序/去重。初始读与提交竞争、真实离开期间完成、运行中切换/重连仍须 S2/S4 实窗补证。
- 收尾：核 launcher52318 及直属组52332、52362、cwd 后主动 TERM；Job `wc_job_N6XncNjJldHfjlcW` exit143 属主动清理，不是产品失败或自然关窗证据。三个组无残留、4657/5768释放、临时配置已删、WAL/SHM回收，仅原 Splash PID89914/8000 保持。未建库/worktree、未修改原故障会话（52条）或采纳候选；本轮无新增候选。未 commit/push。B91/R19 doing；S1 局部实现与证据成立，不代签整体。

**S2 具体实施判据（2026-12-07，沿已获准方案 C）：** 当前 Registry 按 run_id 注册，允许同 scope 并存 owner，active_run_state 扫描后选任一；真实 Channel join 的状态快照与后续 fetchAgentEventsSince 分属两次读取，存在 owner 已退出/切换及旧帧接管的间隙；user_message 可改写 socket scope，过期 author_choice 会 fallback_start_turn，均违反现作者目标。07 §2.6 规定按 scope 唯一 owner、同源快照与接续、准确终态与命令归属。Contract=现 AgentRunState/AgentEvent/author_question/已提交 Interaction；Invariant=重复启动只可能有一个 owner、回复同一当前问题、离开/重新进入只重订阅不新建 run、完成回复只出现于正式历史、未知不当 idle；Boundary=AuthoringAgent/Registry→WorkspaceChannel→现 WorkspaceChat/状态 wire，保持 RequestIR、Provider、DB schema；Consumer=原生创作、控制、问题回复和活动提示。Proof=现直接测试核唯一 owner 与实际问题版本、同源 snapshot、水位及终态消费；实际桌面长短请求、同会话离开/回来与真实停止/终态，不以组件或脚本专用入口代签。Acceptance Driver=现 Tauri 外部原生操作，不新增验收感知逻辑；Exploration=不物化模型材料，不适用。同步退役按 run_id 扫描、独立事件补拉、前端 runId/replayedRunId 与两份运行缓存、问题 fallback、新旧 wire 双轨和专属测试；只保留真实业务能力。

**S2 实施记录（2026-12-07，代码/局部机制及正常创作实窗通过，活动中切换尚未验）：**

- 所有权：原按 run_id 注册并扫描列表的 active_run_state 已退役。唯一 Registry 键为 {work_id, session_id}，值为 run_id；重复启动在现 DynamicSupervisor/Registry 边界返回 session_busy，不另建锁或索引。控制按真实 scope/run 绑定，新创作拒绝只读会话；过期问题按当前 question_ref、source_turn_ref、目标版本、真实 action_id/候选核定，删除 fallback_start_turn，不把旧回复变成新创作。
- 实时交付：当前 AuthoringAgent 单次 mailbox snapshot 同时取得 state 与已发有序事件；Channel 注册在前、读取在后，通过当前真实 owner 和 state/event 水位接续，monitor 与 owner 生命周期同边界，旧 owner 不接管；无 owner 以明确空 snapshot 表达，未取得状态不当空闲，正常终态保留已发生活动但退出临时生成。删除独立 events_since / agent_events_since 及旧前端补拉和 parse 兼容路径。前端单一 agent_runtime(snapshot/state/event) 视图与当前连接绑定；正式历史仍由 S1 权威读取，不另建实时事件账。异常 owner 退出仅作诚实系统提示及刷新，不伪造完成或重派，具体异常恢复仍待实证。
- 作用域：Channel join 核 work/session 真实归属，后续命令不改写 scope。前端删除 activeWork 独立 DTO 副本，依据当前选择与列表读取；重命名目标独立于导航，输入发送状态绑定原讨论，迟到反馈不覆盖已切换页面。问题提示消费真实 question_ref 而非 run_id 的 target。S3 仍需完成作品列表/共享 context、采纳可操作性及全部事实消费者收敛，不以 S2 局部迁移代签。
- 工程：strict compile、xref 零循环、arch_check、git diff --check 通过；前端 typecheck、lint、11 文件88/88、build 通过（原 Vite 大 chunk/动态导入/插件耗时警告仍在）；现测试验证未知与无 owner 区分、同源快照/增量/终态/下一轮替换及真实问题引用。后端现 Channel/AuthoringAgent 直接集成测试已同步迁移到唯一 owner、过期问题拒绝及 scope 不可重定向，无建库授权未执行，不代签并发/异常完整矩阵。旧生产路径 grep 无消费者。
- 实窗：同一 B94 既有测试会话，真实 Tauri 启动并发送只读讨论；`run_mxd8xch4_3` seq230–234，12:28:00.277885Z 权威读取已提交作者输入，12:28:00.298176Z Provider 开始，12:28:48.477967Z 实际完成（48.181s），12:28:48.555040Z 再次 show。两条真实 Interaction（作者输入78字、正式回复3905字），段及结果 completed、pending=0；原作品待采纳数1保持，实际回复显示、临时生成/停止入口退出、输入框可见。原始屏幕截图 SHA256 `24662449a74697cba7ca175783e931d1b7ed4825d883af44312daa4122d319f6`；对外截图仅裁剪实际 App 窗口，未改写内容。操作与观察间隔超过本轮真实执行时间，未完成活动中切换及返回，不能签重订阅 PASS；未重发长任务凑证据。
- 收尾：核实 launcher56642、直属组56656/56686 及 cwd 后主动 TERM，`wc_job_X7vr-lDfq4oTBiTV` exit143 为主动清理，不是自然关窗或产品失败；全部所属进程、4657/5768、临时配置与 WAL/SHM 已回收，仅原 Splash89914/8000 保留。原故障会话仍52条，未新建 DB/worktree、未采纳或修改正式作品、未 commit/push。累计34个新增测试 Run：30 completed/1 cancelled/3 failed。S2 核心实现及正常链路证据成立；活动中重订阅、断线期间完成、真实问题回复/停止/补充及异常 owner 出口等须 S2/S4 补证。B91/R19 doing，不缩小验收义务。

**S3 具体实施判据（2026-12-07，已授权方案 C）：** S2 证据已在本节，不重复回写。实际代码复核：局部 works 与 store.workTitle 重复；目录被档案、阅读分别读取，档案点击章并未被阅读消费；作品级刷新逐键拼接，首读可能丢刷新；卡片以 pending 自行授权，AdoptionService 原作品写入和 Interaction 裁决两个提交，且 source_turn 未命中时回退其他 artifact 行，等待/终态可有同一候选重复交付。Contract=现作品 DTO、目录/正文/档案接口、Interaction 采纳事实及 available_actions，07 §2.6；Invariant=作品身份唯一、同一目录读取和候选裁决权、实际可编辑字段、采纳作品与裁决同事务、跨会话查看不改运行归属；Boundary=现 Work/Interaction/AdoptionRepository→Service/Channel→Query/WorkspaceChat/StructurePanel/ReadingMode/UICards，保持数据库 schema、RequestIR 和模型循环；Consumer=作者真实工作台与阅读。Proof=直接 Query observer/真实组件输入验证共享缓存、不同 scope、当前动作和退役旧入口，现有后端事务/采纳测试迁移，真实原生只读导航与候选显示；没有授权处置既有候选，不以页面点击模拟采纳验收，不建库。Acceptance Driver=真实 Tauri 外部操作，无验收专用产品逻辑；Exploration=不新建作品要素，不适用。同步退役旧 works 状态/书名副本、旧目录查询、失效导航字段、按 pending 自动制造动作、重复会话采纳快照及被替代旧测试；无无关视觉重做。

**S3 实施记录（2026-12-07，核心实现及局部验证通过；原生只读首屏已验，完整采纳未验）：**

- 作品消费：`worksQuery`、`workFactsKey/workFactQuery` 提供按实际身份共享的 Query；store 只保留作品选择与阅读章节身份，移除旧作品列表/书名副本、`SystemContext` 和重复导航字段。档案与阅读共用 `workTocQuery`，正文仍按真实已采纳章节读取。提交/重新订阅统一使相关查询失效并取消过时读取；坐标保留会话级身份。读取失败、未知、真实空态分别呈现，最后补充了离线/旧缓存为空时的诚实显示。
- 采纳权威：`AdoptionRepository.decide` 在同一 immediate 事务内按实际作品、候选、来源与可用动作读取当前裁决、写入作品事实并更新 Interaction；已裁决结果不再次写作品。重复交付以真实当前裁决投影为准。仅正文 body、世界设定 content、人物 summary 提供实际文本编辑，退役无对应写入语义的结构化文本编辑；保留采纳/舍弃。作品收件箱与历史使用同一投影及 `AdoptionCards`，动作来自服务端，不由 pending 自行生成。删除旧双提交服务链、独立会话采纳投影、重复快照字段、回执中的整份结果、旧来源回退查询；最后删除仅测试仍消费的直接写入 `adopt/3`，测试准备数据迁移为真实候选及 `decide`。
- 退役桌面无消费者的上次作品偏好 IPC 与字段，对应测试迁移至真实上下文窗口配置，保留偏好并发读改写及隔离不变量；未改动实际偏好文件。生产引用查重未发现上述已退役状态/入口。
- 工程证据：前端 11 文件 82/82，typecheck/lint/build 通过（最终 job `wc_job_YXZojHpssDcMwct8` exit0；原 Vite 体积/动态导入/插件耗时告警保留）；后端严格编译、xref 零循环、arch_check 通过；Rust 两个偏好定向测试通过（`wc_job__14vxv4lhSFWD14A` exit0）。DB 集成测试已迁移但没有建库授权，未执行；仅加载定义时因未加载 Stub 支持出现提示，不能代签实际事务提交、回滚及并发裁决。
- 原生只读：真实 B94 既有作品首屏显示正确书名、目录、人物及待采纳 1 项；13:01:20.003384Z resume、13:01:20.095112Z show（pending=1，transcript=30），截图 SHA256 `b060f2709e79e0e3346bfdc3f8c03e83b897394acf89c92ff2bdfc3717a94d57`。此证据在最后小范围退役及旧缓存空态修正之前，不能代签最终版本完整实窗。未请求模型，未操作既有候选；AX 树截断，章节跳转与操作按钮完整检查未取得。
- 收尾：外部启动 job `wc_job_-lXljA79c3qElL8c` timeout/exit-1，launcher61960 消失但 Phoenix61974、Tauri/Vite62004 仍存（组长 PPID=1）。核实精确组及 cwd，沿现 process_tree.sh 回收自有两组、删除本次临时配置，4657/5768 已释放，dev WAL/SHM 回收，原 Splash89914/8000 保留。原故障会话 52 条、B94 对照会话 234 条 canonical 均保持；未新增 DB/worktree、未采纳/舍弃已有候选、未改正式作品、未 commit/push。S3 核心代码及局部证据成立，不代签 S4；实际采纳/舍弃、章节跳转、活动中重订阅和相关控制/异常终态仍需真实验收。外层远程超时反例仍独立记录，不扩大为产品正常关闭失败。

**S4 工程收尾（2026-12-07，作者要求收尾；实现收敛，完整业务验收未签 PASS）：**

- 现役代码查重：旧 WorkspaceRuntimeState/LongRunState、历史双写与事件补拉、问题 fallback、独立作品/书名状态、旧采纳直写、旧桌面作品偏好等无生产引用。已退役 next_task_check.mjs 不恢复；现任务排期直接核原文和 Git diff。修正 AdoptionRepository.decide_current 中缺失候选错误元组可能被通用二元组模式当作正常 Interaction 的实际边界，匹配真实 Interaction 与候选 map，补入现集成测试的缺失候选反例（未执行 DB 测试）。不为收尾扩大范围。手动整理按钮原产品取舍仍待作者裁决，不能擅自恢复旧伪 Run 路径或宣布该入口完成。
- 最终验证：后端 strict compile、xref 零循环、arch_check、git diff --check 均通过；不建库的 RequestIR compaction/projection 50/50、Provider HTTP/execution 42/42、Presenter 5/5（job wc_job_rjJSyCd18NxEcLkM exit0）。前端最终 82/82、typecheck/lint/build、Rust 两项真实偏好并发/文件形状测试为 S3 已核证结果，后端缺失候选修正未改变其合同。原 Vite 构建警告仍在。不把测试数当业务验收。
- 最终原生只读：真实 Tauri 正常打开 B94 既有作品，在线、当前会话及档案可见；实际点击阅读模式，AX 树确认书名 B94 验收：天龙长章、返回工作台及第01/03/05/07章目录/正文标题；截图 SHA256 db088b94ab3baf95e6d1fef30371566db583d04f65ea6d848d5d8e6e5dfba587。未调用模型、未改候选。正常工作台→阅读路径通过，不代签从档案点击指定章的定位、故障态或完整采纳。核实 launcher68853、直属组68870/68901 与 cwd 后主动 TERM；wc_job_NNvFUwE44yXJnLYf exit143 是主动清理；三个组无残留，4657/5768/4658释放，临时配置删除，dev WAL/SHM收回，原 Splash89914/8000保留。停机只读记录原故障会话52条、B94对照234条，作品5章/4场景/4稿/9人物/10记忆，原待采纳 art_mxd4k04j_w 仍 TENTATIVE；计数非全库内容哈希。未新增 DB/worktree、不处置作者数据、未推送。
- 完整验收剩余的最小边界：(1) 现采纳事务、当前动作/来源、唯一 owner 和错误提交路径的现役 DB 集成测试需另获明确一次性测试数据库授权，现常驻 dev 库不作可变测试沙箱；(2) 原生运行中离开/回来及离开期间完成、实际停止/补充/问题回复、终态交接与采纳/舍弃/指定章节跳转等按现契约补证，不反复执行长任务尝试赶时序；(3) R19 原 T7/T8 处置及预检整理净收益、独立手动入口等仍依原任务裁决和证据。当前 S0–S3 核心实现收敛，S4 工程收尾；B91/R19 仍 doing / NOT PASS，剩余验收不因提交或任务停手而销账。

**S4 原生补证与授权边界（2026-12-07，基线 7baf3439）：** 真实 Tauri 从 B94 档案点击第05章进入阅读，截图 SHA256 650ba486871ca98b73a374dffa39d0d7f2d97747912fb46fc1d88272373ce7dc，书名/第05章《边地来客》/正文定位正确；返回工作台后候选实际按钮采纳、舍弃可用，未操作原候选。实际进入 d8786842-5248-4dd9-81c7-d4dbba57f2f2 历史会话，13:58:59.074235Z show read_only=true，原生输入 disabled，13:59:23.728768Z 返回 c67f8a2e-2521-4fa0-99a6-1e862dd0eaaa show read_only=false。随后真实原生发送只读范围确认，run_mxdc7v8h_3 seq235–241；14:00:10.010416Z Provider 开始、14:00:25.505555Z 完成并实际进入 awaiting_author（问题 q_mxdc878k_h，两个真实选项）。14:02:16.818256Z 再进入历史会话、14:02:16.888321Z 返回活跃会话，恢复原问题与两个选项（截图 SHA256 36427b070036543252c35a94a3f44a95c43e74ced32bc3f78b234ac3dcceaade）。实际选择“只查看已采纳正文”，14:09:09.037246Z 同一 run 的第二次模型调用，14:09:09.723005Z 完成，14:09:09.739305Z 权威 show；段及正式 TurnResult completed，两条实际作者输入/两条 assistant Interaction（等待问题与正式回复），无新 run、无新增待采纳。等待作者时离开/返回、真实问题答复及同一运行续行通过；不代签物理模型执行中切换/离开期间完成、当前版本取消/补充等其他边界。原 B94 候选仍1项。核实 launcher70774、直属组70789/70819 与 cwd 后主动 TERM，wc_job_rIkPf8E-2CFq6BpI exit143；三组、4657/5768、临时配置均回收，原 Splash89914保留。其后作者授权的原 T7/T8 数据修复见 R19 最新记录，未新建 DB/worktree。作者已确认保留手动整理，归 R19，不另开任务；隔离 DB 仅解释用途未获授权。S4 部分补证完成，完整验收仍 doing / NOT PASS。

**S4 隔离数据库集成补证（2026-12-07，作者已明确授权一次性创建，基线 b18b48f8）：**

- 资源：先核项目仅有受保护的 dev/stage 库，无适格可复用测试库。唯一创建路径 `tmp/s4-integration-b18b48f8-20261207/verify.sqlite3`，独占目录与 0700/0600 权限，由 shell owner PID/PGID 74795、Job `wc_job_Ij_HmyXpsQpVSZcW` 负责生命周期；空库 + 现有全部迁移 + 合成测试数据，不复制或打开常驻库作为测试。MIX_ENV=test、NOVEL_DB_PATH 指向该真实已存在文件，原 DatabaseResource/TestDatabaseResource 准入保持不变。初始直接验证 persistence 2/2、application 12/12、web 6/6，合计20/20。
- 直接事务验收：在现 `adoption_repository_test.exs` 增加一个真实产品事务用例，复用原合成候选 fixture（提取 propose_fixture，原 adopt_fixture 调现 decide，不新增生产入口）。SQLite TEMP trigger 在候选 Interaction 更新前核本事务实际已写入正文，随后拒绝裁决。实际抛出预期 Exqlite.Error，事务结束后重新读取，作品新增卷/章/场景/正文均为0、候选仍 TENTATIVE，无已采纳项；不是外层 Sandbox rollback 冒充真实回滚。移除该临时 trigger 后，两个独立 Task 同时提交同一真实可用动作，两次返回一 adopted、一 already_resolved，正文恰1条、唯一候选 ACCEPTED。第一次竞争测试使用 Sandbox :auto 导致测试主进程持有单连接、Task.await_many 超时；据现连接契约改用既有 Sandbox.start_owner!(shared: true, sandbox: false)，在同一物理连接下独立真实提交，3/3 复验通过。未更改生产逻辑、调大超时或削弱断言。此证据覆盖产品当前单连接模式，不声称跨物理连接并发或真实窗口存储错误反馈已验。
- 完整当前后端回归：Job `wc_job_e8zCeW7JyhgLNeQ6` exit0，seed490165。foundation14、common96、telemetry38、agent148、domain5、persistence37、application46、web36，共420 tests/0 failures。实际运行失败 worker 日志属于现测试明确的故障场景，nonexistent provider warning 属预期反例；不视为实际用例失败。原真实停止/补充、单 owner、问题归属、历史事实和 Web 通道/分页/采纳直测均通过。此前最终前端82/82及原生证据保留，当前仅测试改动。
- 收尾：单库复用所有本轮测试/复验。最终 quick_check=ok，works/interactions/drafts=0；确认无连接持有，通知 owner 退出，真实 Job terminal exit0，`RESOURCE_RELEASED`，整个独占目录、唯一数据库及附属 WAL/SHM/journal/控制文件均已不存在。未新建其他库/worktree、未调用真实模型，常驻 dev 文件及既有 WAL/SHM 时间/尺寸保持，Splash89914/8000保留，4657/5768未监听。未擅自处置作者数据，不复用已释放资源。DB 集成验收及实际单连接并发/回滚验证通过；当前版本仍缺物理生成期间切换/离开期间完成、部分真实桌面控制及实际采纳操作，手动整理和原故障会话续行等归 R19，B91/R19 仍不代签完整 Done。后续若确需再建库（包括手动整理实现的真实数据库迁移/集成），按 AGENTS 另获明确授权，不把本轮授权当永久建库许可。

### 作者交互与执行生命周期前向核定（2026-12-08，独立后续义务）

作者批准 B87 先修真实交互与旧材料供给，B91 承接运行控制。现役 `AuthoringAgent` 源码核定：propose_* 普通工具循环只存工具交换、state.artifacts 累积，候选可操作交付与等待/终态耦合；ask_author 固定暂停、回答固定再次调用模型，多个问题只留最后一项，问题交付未同时生成候选裁决动作；最大步数走 finalize_completed 不等于目标达成。按愿景/本任务§1：真实交互交付独立于 Run；非阻塞继续独立工作，只有剩余目标真实依赖裁决才等待，收到决定可继续或机械可证目标达成时直接结束，拒绝/失败/部分裁决/超时不冒充完成；不自动复活已结束Run，保持作者授权、会话归属、累计资源和现唯一owner，等待释放物理执行资源。先证明最小现役合同，不恢复退役多Agent/Goal/DAG/事件框架；新增结构、等待表达及重连策略尚待B91独立核定，不阻塞B87实际裁决供给，旧真实等待/恢复证据保持。

### 目标驱动执行与固定步数退出（2026-12-09，作者裁决）

**状态：doing，阶段1–4实际应用集成通过；阶段5真实桌面已证必要等待/同 Run 回复、独立候选、一次目标连续交付第3–12章、运行中采纳及后继供给、离开期间完成与恢复、真实连接失败及恢复。业务内容准确性/篇幅部分通过，连接状态刷新与原生多页翻阅仍缺闭环证据，不代签整体完成。** 初始代码基线 8594a3c9，固定 `@default_max_steps 8` 与 20 硬帽由 e16f0584（2026-12-07 02:28）引入，9d10d657 修改终止处理及文案但仍走 finalize_completed。没有核到 8/20 作为普通任务统一上限的作者裁决或任务依据。初始 `AuthoringAgent.start_turn` 接收 max_steps/author_limits.max_steps，普通 UI 无用户主动配置入口；run_state_dto 供应 remaining_steps 但后续模型实际请求不知应用停止原因。此处不把历史开发者署名解释为作者业务授权。当前实际实施及验收证据见下方阶段1检查点。

**真实 dev 反例（北京时间 12月8–9日）**：旧默认会话「一直写，直到第12章写完」的8次模型请求均 HTTP200，只产生第3、4、5章及重复候选，目标未完成而状态 completed；新会话 09445695-7c0c-4d45-8205-13816f573125 在 00:21:06 创建，隔离历史正确，正式作品仍可读。00:21:29 的人物档案任务8次成功调用（概况/人物/正文搜索/5章读取），无新候选就完成；00:22:11 追问为什么结束，实际 pcall_mxewqd2n_49 请求27条 messages 无真实停止原因、无剩余步数、无应用结束提示，后继回答误称断线，补生人物候选并被作者采纳。00:23:10 的人物关系盘点8次成功读取（人物、目录、6次正文搜索），无最终盘点答复。新会话首个有效请求 2910 tokens，最后52872；不是旧会话整段串入，长历史治理仍归 B95，不用固定步数掩盖。原件为实际 log/llm-calls/dev/2026-12-08.jsonl 第28–35条、2026-12-09.jsonl 第2–9、10–11、12–19条及 log/app/dev/2026-12-09.jsonl、真实会话只读 HTTP。首次 Strata 连接拒绝为独立真实失败；后续 Splash 无该故障，不混因。作者已手动确认此前同源重复显示问题解决，相关修复 8594a3c9；不代签其未运行的 DB 集成或全部回归。

**当前实施顺序（五阶段，替代先候选再处理固定步数的旧顺序）**：

| 阶段 | 目标与最小闭环 | 独立判据 |
|---|---|---|
| 1（P0） | 取消普通任务固定 8/20 步、max_steps/remaining_steps 配置/消费；实际终态与关键事实同源供应。先核现 AuthoringAgent/SessionHistory/AuthoringSessionLog/TurnResult/Channel/UI 与现真实容量/超时/取消，不恢复旧预算框架。 | 同一有效目标可跨越第8、20步完成（确定性有进展序列），简单任务仍可一步正常结束；实际取消、资源限制、失败与部分交付可辨，已提交事实保留；后继模型实际请求能知道真实停止原因。不为实模凑步数或强制额外推理。 |
| 2（P0） | 候选及时独立交付，真实作者动作、待裁决成果与正式作品分责；本轮进展供后续执行，不等待整个 Run 终态或擅自写 canon。 | 多步生成 A/B，各自真实交付/可裁决且无同源重复，早期采纳/舍弃不丢失、作者可继续独立工作，重复创作场景按真实目标区分有意多版本。 |
| 3（P0） | 只在确实依赖作者决定时等待，支持多问题、决定后继续/直接结束、补充/停止/恢复及迟到结果；复用现 owner 和控制边界。 | 不需要答复时不阻断独立工作，必要等待可恢复且释放物理执行资源，真实取消不冒充完成，作用域/过期回复/已提交效果不退化；不自动复活终态 Run。 |
| 4（P1） | 基于实际材料与成果识别确有价值的无进展反例，复用来源、版本、覆盖、反馈和已有历史；不建通用循环评估器或新模型评审。阶段1仍保留真实资源与取消边界；若实证出现无进展风险，可将最小必要处理前移，不为假想风险加固定次数。 | 同源未变重复读取或同一不可修正错误可据事实停止；不同章/不同版本/真实纠错或有意不同候选不被误拦。 |
| 5（P0） | 在当前桌面产品完成集中真实验收，结合作者真实创作反馈。 | 人物档案生成并交付、人物关系盘点、连续创作至第12章（分别核候选生成与正式采纳，不把二者混同）；正常一步、多步、等待/控制及资源终态；同源请求/响应、实际原生显示、历史与作品事实对账。B91 S4 原有效独立缺证不代签；先独立定义判据，不以固定 Token 或调用数判断文学质量。 |

取舍依据见 VS-00L §20.8.8。按 AGENTS 先查重、再核现役契约字段与全部消费者、实施与独立验证；不新增 DB 表/Agent/Goal/DAG/预算框架，不恢复已退役实现。B93 大纲错误等真实前置缺陷按 NEXT 原条件处理，其他任务池排序不扩大。此裁决仅更新文档，不启动代码、不新增数据库/工作树、不重启 dev、不触发模型；保留所有既有真实证据与作者数据。

**阶段1检查点（2026-12-09，基线 8594a3c9）：**

- 主工作树直接实施：删除 `AuthoringAgent` 的默认8步、20硬帽、max_steps 参数解析及步数到限走 completed 分支，退役剩余步数 DTO；前端 `schemas.ts`、`socket.ts` 同时移除 author_limits、remaining_steps 及无消费者的参数/类型。保留真实 step_count、现请求容量、超时、取消、唯一 owner 与作者裁决边界，不新增配置、预算框架、数据库表或执行实体。
- 直接回归用例 `AuthoringAgentTest`：同一作者目标连续21次不同线索检索，每次核上一轮实际工具响应已进入下一次请求，第22次模型响应正常收束；核唯一作者输入、21个工具交换及同一 run 的完成状态。该集成用例已编写，尚未执行（本轮无建库授权），不代签跨步数实际通过。
- 真实工程证据：`mix compile --warnings-as-errors`（首次发现已无消费者的 finalize_completed 默认参数，删除后复验通过）、`mix format --check-formatted`、`mix xref graph --format cycles --label compile-connected --fail-above 0`、`mix run --no-start scripts/arch_check.exs`、生产源码旧步数参数引用查重及 `git diff --check` 通过；前端 `pnpm typecheck`、`pnpm lint`、`pnpm test -- --run` 通过（14文件、102测试）。未启动桌面、调用真实模型或创建数据库/worktree；保留进入任务前的66项文档WIP，未提交/推送。
- 阶段1尚未完成：实际取消/失败目前仅有段终态和 Interaction 系统文案，未形成后继模型可消费的真实停止事实；正常/部分完成及 Provider 真实截断语义仍需核定，不能将停止等同目标达成。下一步沿现 SessionHistory/AuthoringSessionLog/RequestIR 同源合同补齐终止事实及实际请求证据，再验证21步/一步/资源与取消回归，之后进入独立候选交付。需要真实后端集成验证时另获一次性独占合成测试库授权，常驻库不作测试沙箱。阶段2–5与原 S4 剩余验收不变，B91 保持 doing / NOT PASS。

**阶段1继续实施：终态与后继模型事实（2026-12-09，基线仍 8594a3c9）：**

- 复用现 AuthoringAgent.persist_transition 与 AuthoringSessionLog 短事务；正常模型响应、等待作者、真实取消、失败和 Provider 明确输出不完整分别携带 transition_reason，段 header、TurnResult.agent_run 和 canonical scope_update 同源提交。后继运行实际选窗按既有 RequestIR 供给该事实；不把历史等待/结束变成当前授权、主动 Base 或目标完成判据，不补造历史缺失原因。空白模型答复不再由应用编造完成文案；明确截断的原始非空文本仍保留，失败通知与原始模型内容分责。恢复执行时段当前原因清空，原始等待事实不重写。无新增表、框架、验收入口或生成器。
- 独立产品直接验证：现 Agent 集成用例补正常/等待/取消/失败及下一次模型真实请求中可见原因，新增 Provider 输出截断后保留原文、终态失败且后续仍供给真实原因的反例。原21次不同检索/第22次正常回应判据保持，相关集成尚未运行（未获建库授权）。RequestIR 直接测试核等待事实既不是主动 Base，也不能作为压缩替代依据，并核三种真实 wire 保留该事实。初次修改将既有合法资格更新排除在压缩替代判据之外，导致1个旧测试失败；收窄为只排除新运行变化事实，复验99/99（0 failure），未弱化旧断言。
- 本次实际证据：Common 全量99/99，SessionHistory 直接测试10/10、Presenter 5/5（MIX_ENV=test mix run --no-start，不启动 DB），strict compile、format、xref 零循环、arch_check、git diff --check 通过；前端 typecheck/lint/14文件102测试通过。当前主工作树唯一，未新增 DB/worktree、启动桌面、触发真实模型或重启既有开发进程；既有并行文档 WIP 保留。未 commit/push。
- 阶段1尚不签 PASS：真实应用 owner→事务→后继 Provider 的集成证据以及原生桌面证明待补。核本机 priv/tmp 中仅见现 dev/stage 库，二者不作可变测试沙箱；需另获明确一次性合成测试库授权才能跑上述集成，且用完立即关闭并回收主库、WAL/SHM/journal 及专属目录。后续候选独立交付仍归阶段2，S4 原未取证项保持，B91 doing / NOT PASS。

**阶段1实际应用集成验收（2026-12-09，HEAD 8594a3c9 + 阶段1代码 WIP）：**

- 作者明确同意本次唯一隔离库 `tmp/b91-stage1-20261209/verify.sqlite3`。现 dev/stage 均非合成测试库，不能复用；主工作树中独占目录（0700）、空文件（0600）、现迁移及合成测试数据，MIX_ENV=test 与显式 NOVEL_DB_PATH，保持 DatabaseResource/TestDatabaseResource 准入不变。唯一资源 owner Job `wc_job_4Ed5UAQZsahfL68q`，未复制作品库、不调用真实模型、不新建 worktree。
- 实际 Agent 集成15/15（seed 634150，TARGETED_EXIT=0）：同一作者目标21次不同工具检索、第22次响应正常结束，真实后继模型请求含上一工具反馈；正常/等待/取消/失败与不完整输出的持久事实、后继请求、作者补充后续行、原有候选和公开叙事边界均通过。Provider 替身仅控制输入/结果，执行及事务走现产品路径。
- 默认根 `mix test` 在无独立测试的 novel_test 支撑 app 因缺 test_helper 停止（不是业务失败）。按现根 mix check 的明确八 app 测试范围，复用同一隔离库执行 `mix test apps/novel_agent/test apps/novel_application/test apps/novel_common/test apps/novel_domain/test apps/novel_foundation/test apps/novel_persistence/test apps/novel_telemetry/test apps/novel_web/test`；Job `wc_job_8t-v6fRddNTt120h` exit0，seed 134379，foundation14/common99/telemetry38/agent149/domain8/persistence40/application64/web37，共449 tests/0 failures。故障用例日志属预期真实进程退出/未知 Provider，不是额外失败。不恢复 novel_test 的空测试入口，不增加测试脚手架。
- 全量完成后核无连接持有，通知原 owner 收尾；owner 最终 exit1 保留首次错误退出状态，实际输出 quick_check=ok、RESOURCE_RELEASED，独立复查专属目录及唯一数据库/WAL/SHM/journal/控制文件不存在。现 dev/stage 文件尺寸/mtime 及原有 WAL/SHM 列表未变化，唯一主工作树保持；未重启桌面，不留后台任务或新库，不提交/推送，保留并行文档 WIP。本次建库授权已消耗且回收完成，不自动延续到下一批。
- 阶段1代码与应用集成通过；真实模型及 Tauri 体验仍在阶段5集中取证，不能代签。下一实施阶段2候选及时独立交付，保留阶段3–5及原 S4 缺证，B91 仍 doing / NOT PASS。

**阶段2实施检查点（2026-12-09，HEAD 8594a3c9 + 阶段1、2 WIP）：**

- 开工核定：现 AgentTools 只构造暂定候选，原 AuthoringAgent 累积 state.artifacts，在正常结束/失败/取消/等待时形成候选 TurnResult，普通工具交换仅保存公开叙事；旧等待还可能不含采纳动作。前端既有 WorkSessionService/AdoptionRepository 单事务投影与 session_facts_changed 刷新已经支持活跃运行中采纳，无需新入口。阶段2契约为每个真实闭合工具交换原子提交本批工具反馈、候选及动作与真实叙事（可无叙事），然后通知，问题独立提交，Run 继续。已提交候选仅有其原交付身份，后续终态不重发。保留现采纳事务、正式作品门禁、作者数据、同一会话唯一 owner 与后继模型已提交作者裁决供给。
- 实际修改：AuthoringAgent 每次交换以局部 artifacts 构建交付 TurnResult，候选独立于 Run；删除累计 state.artifacts、无消费者 last_turn_result/pending_artifact_refs 及重复 ui_cards 生产/前端 schema。已提交 Interaction 与工作台权威投影是唯一可裁决入口，历史已存在重复记录的实际裁决投影保持（不改写旧作者数据）。无公开模型文本仅交付候选，空正文不渲染，无假助手文案和虚假流引用；等待问题独立，已交付候选不进入等待或终态。原 step_count 仅用于不可靠地推测 tool_called，退役该计数副本并在实际工具交换更新真实工具事实；实际步骤、Provider 与 Token 统计取既有 canonical/telemetry。现 SessionHistory/AdoptionRepository 裁决供给复用，已发物理请求不追溯改变，不加自动采纳、循环判定、通用调度框架或新表。同步更新 VS-00L §20.8.8、07 §2.6。
- 独立验证设计：迁移旧终态候选断言为实际 running 交付/权威 inbox，终态不含重复候选；增加同一 Run 两次不同版本生成，第二/三次物理请求受控等待期间作者早期采纳 A、舍弃 B，后继真实模型请求获两项对应真实裁决、canon 只含 A，直接数原 Interaction 候选出现次数各1（不以 inbox 去重掩盖重复写入）。现失败反例增加真实已交付候选并核终态不重投、后继请求不丢失；Channel 原正文/阅读/导出场景在下一请求实际执行时采纳并确认终态不复活；前端真实 ConversationTimeline 增无叙事候选活跃时可裁决、结束后原位置显示已采纳的测试。已编译三份后端直接测试定义，但未运行需 DB 的测试。无新增测试框架或验收专用产品逻辑。
- 实际工程证据：strict compile、format、xref 零循环、arch_check 与 scoped diff-check 通过；前端 typecheck、lint、14 文件 103/103 及 pnpm build 通过（保留现 Vite chunk >500kB、无效动态导入提示）。首次前端 typecheck 发现新测试 Map 类型推断过宽，按实际 AdoptionInboxEntry 修正并复验；未降低断言。阶段1 449/449 仅证明其原冻结代码，不能代签本阶段的新实现。
- 本次无新数据库授权，未启动 DB/真实模型/Tauri，未新增 worktree。阶段1 隔离库已收回，后端 Agent/Adoption/Channel 专项及八 app 全量回归需要重新申请唯一一次性合成库 `tmp/b91-stage2-20261209/verify.sqlite3`；现 dev/stage 不用于可变测试，验证结束立即关闭并回收该库及附属文件。保留其他并行 WIP，尚未 commit/push。阶段2仍不签 PASS，下一步专项及全量复验；阶段3–5 与原 S4 缺证保持。

**阶段2实际应用集成验收（2026-12-09，HEAD 8594a3c9 + 阶段1、2代码 WIP）：**

- 作者明确同意本次唯一隔离库 `tmp/b91-stage2-20261209/verify.sqlite3`。独占目录（0700）、空文件（0600）、现迁移及合成测试数据，MIX_ENV=test 与显式 NOVEL_DB_PATH；保持现 DatabaseResource/TestDatabaseResource 准入。唯一资源 owner Job `wc_job_iI9LXb7sn4kHunXq`，未复制作品库、未调用真实模型、未新增 worktree。
- 实际专项22/22（seed 559730，Application 18/18、Web 4/4，TARGETED_EXIT=0）：现 Agent/Adoption/Channel 链路通过；同一 Run 在继续执行期间交付并采纳 A、交付并舍弃 B，后继模型请求获真实裁决，canon 只含 A，原 Interaction 各候选出现一次，终态不重发；失败反例保留已交付成果及后继请求来源；Channel 实际执行期间采纳、终态不复活候选及阅读/导出/幂等断言通过。
- 同一隔离库按根 mix check 的现八 app 范围完成全量后端回归（seed 145575，FULL_EXIT=0）：foundation14/common99/telemetry38/agent149/domain8/persistence40/application65/web37，共450 tests/0 failures。unknown provider、provider_worker_failed 为既有故障注入用例的预期日志，不是测试失败。前端103/103及构建证据见上一检查点。此轮未修改业务/测试代码、未降低断言。
- owner 正常 exit0；关闭连接后 quick_check=ok，输出 RESOURCE_RELEASED；独立复查本次专属目录、数据库/WAL/SHM/journal 不存在，阶段1库仍不存在，dev/stage 文件尺寸及 mtime、原 WAL/SHM 列表未变化；唯一主工作树保持。未重启桌面、不留本次数据库与后台 job，未 commit/push，保留其他 WIP。本次一次性数据库授权已消耗，不自动延续。
- 阶段2代码、前端及实际应用集成通过，下一步阶段3必要等待与作者控制；不代签真实 Tauri/实模、原 S4 缺证及整个 B91，保持 doing。后续新增测试库须另获明确授权。

**阶段3实施检查点（2026-12-09，HEAD 8594a3c9 + 阶段1–3代码 WIP）：**

- 核现役缺口：ask_author 固定暂停、同组最后问题覆盖之前、任何答复强制推理，主输入被单问题接管；已提交输入重传没有原身份查验。选择最小真实动作分责：ask_author 交付，wait_for_author 明确必要依赖及 resume/finish，收集型 finish 仅在所有开放问题真实回答且无需后续模型工作时直接结束。实际运行中回答中断尚未接纳的旧推理，以现 owner/token/Task 退出后续行，避免旧未接纳结果产生工具效果；不改变其他问题或目标版本。明确补充更新目标、关闭旧问题；部分答复仍等待、等待时无模型 Task，实际取消/终态关闭问题。复用既有短事务、Interaction、canonical、Registry 和实际状态投影，不增表、Agent、调度器/评审。等待期限按该次真实等待身份，不被快照查询延长。具体落点 VS-00L §20.8.8、07 §2.6、UI46 §9.7 前向说明。
- 同身份输入沿 work/session/turn_id 查实际已提交 Interaction，开始/补充/回答按原提交类型、内容、run/问题/动作/目标版本精确比对，返回原身份与可取得的实际 owner 状态；占用身份在原事务拒绝，异内容冲突不复活运行。问题裁决同步更新持久问题行与 canonical author_question_resolved，原作者输入只提交一次。前端主输入与各问题独立，开放问题不限当前分页并核实际 live refs/版本，保留分题草稿，问题回复使用现 Outbox 提交与同身份确认；保持原未确认输入不自动重派策略，不声称新增自动重连 Outbox 重放或冷启动 durable 恢复。
- 独立验证设计：现 Agent 集成用例由旧 ask 必停迁移为多问题交付→独立读取→显式等待→部分答复保持等待→全部答复后实际请求消费；增 finish 仅一次模型调用、开始/答复重传与异内容、等待时补充/版本变化/取消、活跃 Provider 中答复与迟到旧候选拒绝，旧公开叙事/问题分责用例保持独立真实记录。测试定义编译成功，**需 DB 的新增及回归用例未运行**。前端直接渲染多问题独立草稿/回复及保留整体补充/停止；Common 99/99（seed 614645）无库运行通过；前端14文件104/104，typecheck/lint/build 通过，原 Vite 体积与动态导入告警保留。strict compile、format、xref 零循环、arch_check、git diff --check 通过。初次新增 UI 测试发现停止文案与等待态不符（停止生成），修正实际 aria-label 为停止创作后复验通过；编辑过程一次 Channel 语法错误修正后完整工程检查通过，未降低产品断言。未调用真实模型/Tauri、未新增 DB/worktree、未提交或推送；前两阶段隔离目录确认不存在，保留其他 WIP。
- 下一步须明确授权唯一一次性合成数据库 `tmp/b91-stage3-20261209/verify.sqlite3`（空文件+现迁移+合成 fixture，不复制/打开常驻库做测试，测试/必要修复复验结束即回收）后运行当前 Agent/Adoption/Channel 专项及八 app 全量回归。阶段3仅代码与当前工程证据成立，真实事务、异步和重传断言待执行；原 S4、阶段4–5及当前实模/Tauri 均不代签，B91 保持 doing/NOT PASS。

**阶段3实际应用集成验收（2026-12-09，HEAD 8594a3c9 + 阶段1–3代码 WIP）：**

- 作者明确同意唯一隔离库 `tmp/b91-stage3-20261209/verify.sqlite3`，独占目录/空文件（0700/0600）、现迁移与合成数据，MIX_ENV=test、显式 NOVEL_DB_PATH、现准入不改；唯一 owner Job `wc_job_l2-9r0IZ89aGmu1t`。不复制作品库、不调用真实模型、不新增 worktree。
- 实际专项25/25（seed 166497，Application 21/21、Web 4/4，TARGETED_EXIT=0）：多问题交付后独立工作、显式等待、部分回复不恢复、全部必要回复后的同一 run 续行、收集型 finish 不额外推理、等待时补充/停止、输入同身份重传及异内容冲突、运行中回复导致迟到旧候选不能产生效果，以及已有交付/采纳/Channel 业务回归通过。
- 同库全量八 app（seed 43716，FULL_EXIT=0）：foundation14/common99/telemetry38/agent149/domain8/persistence40/application68/web37，合计453 tests/0 failures。预期 nonexistent provider 与 provider_worker_failed 故障测试日志不计失败；未为通过测试修改生产代码或断言。前端104/104及构建证据见上一检查点。
- owner terminal exit0；无连接持有后 quick_check=ok、RESOURCE_RELEASED；独立复查三阶段独占目录均不存在，本次库及 WAL/SHM/journal/控制文件均已回收。dev/stage 文件尺寸及 mtime、既有 WAL/SHM 列表与执行前一致；唯一主 worktree 保持、git diff --check 通过。未重启应用、不留本次后台任务、不提交/推送，保留其他 WIP。一次性建库授权已消耗，不自动延续。
- 阶段3代码、前端及实际应用集成通过；下一步阶段4基于真实证据的无进展识别，不恢复固定步数限制，不为假想循环新增框架。真实模型行为、当前原生界面及原 S4 缺证仍需阶段5集中验收，不代签 B91 完成。

**阶段4实施检查点（2026-12-09，HEAD 8594a3c9 + 阶段1–4代码 WIP）：**

- 现役核定：只读观察已有实际来源版本、coverage、next_offset、canonical 调用身份，实际 RequestIR 选窗含已供应/资格变化，AgentTools 拥有读口与确定性校验，AuthoringAgent 仍唯一终态 owner；无现役通用无进展机制，不恢复旧预算或循环框架。重新只读核对原日志：12月8日第28–35条为第3/4/5章提案、3/4章回读和不同实参的第3/4章再次提案；12月9日第2–9条为 profile/characters/正文检索/1、5、4、2、3章读取，第12–19条为 characters/chapters/六次不同实参检索。全部 HTTP200；实际记录不证明这些读取为完全重复或无限循环，前两类盘点主要是有效探索，旧固定8步退出是已证根因。不同内容的同章候选不因章序判死循环。以合成确定性反例核无进展，不倒签真实已发生的无限循环。
- 最小机制：复用实际 RequestIR 的当前 Run 相邻闭合交换及新工具回执，比对同工具/实参、真实来源非空版本、实际内容/覆盖/分页/状态；确定性工具参数错误仅从实际校验产生稳定 error_code 和 retryable=false（unknown tool/facet、empty query/question、invalid wait mode），不按普通错误文案或未知 I/O 重试资格推断。确认性重复可执行且增加同源 progress_feedback，已实际供应反馈仍重复且前后整批没有其他进展、无开放问题或等待时才由现 owner 提交真实 failed/no_progress，当前/前次调用身份随同末次实际交换和既有终态事务保存。不新增 Run 计数、数据库表、全量历史扫描、状态副本或评审模型。新版本/参数/范围/作者事实、有效交付与问题不拦；仅覆盖可证相邻重复，不声称能识别交替长周期、语义相似候选、公开叙事内无进展或全部动态错误。故意多次重复查证若始终不产生新证据仍可能触发该判据，阶段5核实际需求，不以机械检测冒充创作目标完成。对应 VS-00L §20.8.8。
- 直接验证：现 SessionHistoryTest 增实际选窗和三协议投影的反馈/停止证据，确认新 query/version/coverage、缺版本、候选混合交付、新作者输入、实参纠错与未知错误资格不判停止；SessionHistory/Presenter 共16/16（seed679508）通过，Common 99/99（seed411585），前端14文件104/104、typecheck/lint/build，strict compile、format、xref 零循环、arch_check 与 git diff --check 通过；工程 job wc_job_bZWtwnztlEPo5Oq2 terminal exit0。原 Vite 大 chunk/动态导入告警保持。初次日志解析未剥除时间前缀，按实际格式重读；一次额外 end 导致 format 失败，修正后严格编译和工程复验通过。现 Agent 直接集成增候选交付后同源复读→实际模型收到反馈→再次无进展终态→后继真实请求/新目标可读，确定性空检索反例及修正参数继续；既有跨21步、真实版本变化及双候选等保持。集成测试定义已编译，**未运行需 DB 的测试**，不得以无库纯测试代签真实事务与 Provider 反馈链。
- 本次未创建 DB/worktree、不调用实模、不重启、不提交/推送，保留作者数据与并行 WIP。下一步须明确授权唯一一次性合成库 `tmp/b91-stage4-20261209/verify.sqlite3`，专项及八 app 全量回归复用同库，结束回收主库/WAL/SHM/journal/专属目录；前3次授权已消耗。阶段5集中真实桌面/实模仍未验，原 S4 缺证保持，B91 doing / NOT PASS。

**阶段4实际应用集成验收（2026-12-09，HEAD 8594a3c9 + 阶段1–4代码 WIP）：**

- 作者明确同意唯一隔离库 `tmp/b91-stage4-20261209/verify.sqlite3`，独占目录/空文件（0700/0600）、现迁移与合成数据，MIX_ENV=test、显式 NOVEL_DB_PATH、现准入不改；唯一 owner Job `wc_job_NhVW3AendTIofTSl`，不复制作品库、不调用真实模型、不新增 worktree。
- 实际专项43/43（seed 9137，Application 39/39、Web 4/4，TARGETED_EXIT=0）：真实 Agent 的重复材料反馈进入后继实际请求，仍无进展后提交 failed/no_progress 及实际调用身份，原已交付候选保留；确定性错误重复及修正参数、新目标读取同源材料、跨21步合法执行和现作者控制/采纳/Channel 回归通过。实际选窗与三协议供给直接测试同时通过。仅证明已实现的相邻证据判据，不代签所有复杂循环或真实模型创作质量。
- 同库全量八 app（seed 825364，FULL_EXIT=0）：foundation14/common99/telemetry38/agent149/domain8/persistence40/application71/web37，合计456 tests/0 failures。既有故障注入日志 nonexistent provider、provider_worker_failed 为预期反例，不计失败。未为通过测试修改生产代码或降低断言；前端104/104及构建证据见上一检查点。
- owner terminal exit0；关闭连接后 quick_check=ok、RESOURCE_RELEASED；独立复查四阶段独占目录均不存在，本次库及 WAL/SHM/journal/控制文件已回收。dev/stage 主文件尺寸及 mtime、既有 WAL/SHM 列表与执行前一致，唯一主 worktree 保持，git diff --check 通过。未重启桌面、不留本次后台任务、不 commit/push，保留其他 WIP。本次建库授权已消耗，不自动延续。
- 阶段1–4代码及实际应用集成通过；下一步阶段5先核当前原生桌面/真实 Provider 与独立业务验收输入、观察证据及停止判据，明确实模资源与合成验收数据边界后执行。重点人物档案、关系盘点、跨章持续创作至第12章，候选与 canon 分责；原 S4 缺证保留，不把测试数量当文学质量或 B91 完成证据。任何新建库须另获明确授权。

**阶段5启动核定与独立业务验收矩阵（2026-12-09，HEAD 8594a3c9 + 阶段1–4 WIP）：**

- Contract/Invariant/Boundary：以 VS-00L §20.8.7–8、07 §2.6、B91 五阶段与当前正式桌面规则为准；同一 Run/真实作者目标、候选与正式采纳分责、问题及裁决归属、实际停止原因、原记录及资源收尾。Consumer/Proof/Acceptance Driver：真实 Tauri WebView/AX、真实后端与本地 Splash 的实际请求/回复、Interaction 与 canonical、作品档案/阅读结果交叉核账；原生操作不以 API/浏览器/Stub 代签。Exploration：现役唯一 owner、现 TestDatabaseResource、生产采纳边界与既有 R19 隔离启动/AX 证据已核，不新增框架或产品验收感知代码。
- 环境实际预检：主工作树唯一，git diff --check 通过；现 dev 后端 PID52492/4657、Vite 52720/5768、桌面 debug app 52790、原 Splash 89914/8000 均属于进入任务前的运行资源，不终止、不重启、不向其中提交作者动作。Splash GET /v1/models 返回 local/Q5-PLE8，未进行生成；Runner macOS AX trusted=true，当前 windows 列表仅 ChatGPT/系统菜单，应用发现包含 AI Novel Studio，不能把已有进程或授权状态当成当前 WIP 实窗验收。4658/5769 空闲，OriginPolicy 明确支持 5769。priv 下仅 dev/stage；tmp 无适格库；历史 artifacts 中仅 pnpm index.db，不是产品验收库。前4个临时库已回收，新专属路径与隔离 profile 不存在。现 dev.sh 固定使用常驻 dev DB，且 before-tauri-dev.sh 会回收配置端口的监听进程，不能用于本次隔离；复用真实 debug Tauri 与独立端口 overlay，独立 Vite strictPort，不对原监听进程做清理；后端采用已获准的 MIX_ENV=test 临时资源准入、真实 Splash provider（不在验收阶段使用 Stub）、当前产品实际运行策略，记录与 dev 的环境差异。
- 合成输入预定：一部临时作品《青灯渡》，通过现有产品 fixture/采纳事务准备两章已采纳正文，不计入实模验收成果。第1章《铜匣》：沈砚曾任捕快，现替林棠的药铺查账；林棠委托沈砚查失踪药材，借给他铜匣钥匙；赵衡是渡口管事，要求未核清账目不得离开。第2章《雨夜账册》：沈砚在铜匣发现五月初七的两笔矛盾药材记录，林棠明确称自己没有写第二笔，赵衡承认当天替人保管过匣子但未说明来人身份。沈砚决定先查原账不指认罪犯。事实控制：明确委托与雇佣、钥匙交接、管事与证人关系；谁写第二笔、年龄、亲属或恋爱关系未确定。测试文稿与作者真实作品隔离；种子内容不写入常驻库。
- 业务 A 人物档案：原生发送「根据已经采纳的第1、2章，整理三位人物档案并生成可采纳候选，区分明确事实和未知信息，不自行补全身份关系。」独立核三位身份、来源事实、真实阅读供给和实际候选身份，未采纳前人物 canon 不变；作者替身可在合成作品范围内原生采纳符合事实的候选，拒绝错误/多余候选并保留证据。只有读材料、口头称已生成或错误档案，不算通过。
- 业务 B 人物关系盘点：原生发送「基于已经采纳的正文和人物档案，盘点沈砚、林棠、赵衡之间已经建立的关系，分别说明出处、目前冲突与尚未证实的推断；只做分析，不新增设定候选。」独立核三组关系、真实章节/档案来源、未证实第二笔作者不被定罪，不擅设亲缘/恋爱，不产生额外写入。完成的是作者可用、有出处的回答而非工具调用数量或 HTTP200。
- 业务 C 持续写至第12章：从合成第1、2章出发，原生一次输入「沿现有故事，从第3章持续创作至第12章；按章交付正文候选，每章约200–400字，保持人物与线索连贯。不要等全部生成后才交付，除非剩余工作确实依赖我决定，否则继续。不要擅自采纳。」字数取小样本是本次验证取舍，不修改正式产品策略、不代签完整长章文学质量。独立核第3–12章每章正文、不同真实候选身份和跨章逻辑，生成与正式写入分账；原生作者替身逐项审核并采纳合适候选，拒绝错误候选，不能用 API 自动代签，不能凑章或重复发起 Run 掩盖中断。比较实际物理请求、活动时交付、作者裁决、后继模型供给、终态、目录和已采纳正文。未达12章/仅候选而未采纳如实标注；实模能力失败与应用机制缺陷分因。
- 控制/原S4：在上述实际任务中尽可能复用运行中切换会话、离开期间完成与返回，完整分页按持久 Interaction 顺序对账；实际必要等待/独立提问与回复、补充/停止、问题历史不复活等按现能力核，简单任务与实际结束事实区分。真实连接故障只对独立验收实例使用未监听端点并恢复，不停止共享 Splash 或常驻服务；原 S4 中已证项不盲目重复，仍缺证单列。失败、异常、真实资源受限或主动停止留原件，不以固定步数或额外模型评审作为结束。最终保存必要合成请求/回复日志、原生截图、对账摘要与源基线，不能保留整库冒充证据。
- **资源授权待确认：** 唯一新库 `tmp/b91-stage5-20261209/verify.sqlite3`，独占目录、空库+现迁移与上述合成数据，无复制、借用常驻库；主工作树，独立本地后端4658/Vite5769、profile b91-stage5-20261209、现有 Splash local/Q5-PLE8（仅本机实际推理，不使用云端付费 API、不改原模型设置），单一验收 owner 管理进程与路径。预先确认路由/实际窗口和资源空闲后才操作；如果发现另一应用占用或无法区分原生窗口，停止本轮而非影响既有实例。成功/失败/取消/本轮资源用途终止均先停止自有写入、核实际 Task/进程退出并释放端口和连接，再回收唯一数据库及 WAL/SHM/journal、临时配置/独占 profile，必要合成日志与截图保留于 `artifacts/slice-verify/b91-stage5-20261209/`，不留后台执行或新 worktree。本轮仅预检与验收矩阵，不建库、不启动桌面、不发真实模型请求、不提交/推送；B91 doing/NOT PASS。普通“开始”不满足 AGENTS §数据库明确创建授权。

**阶段5 实际原生验收（2026-12-09，作者最新裁决与开发作品隔离）：**

- 首次获授权隔离启动：唯一 `tmp/b91-stage5-20261209/verify.sqlite3` 与两章合成 fixture 已创建，真实 Tauri 独立窗口启动。MIX_ENV=test 外层启动配置漏接 dev 已有 `NovelWeb.OriginPolicy`，5769 Origin 被拒，未提交任何作者输入、无实际生成；非产品 OriginPolicy 缺陷。owner `wc_job_JIOmTm3J5rbDJmRm` 受控结束，exit0，独立核验库/sidecars/独占 profile/4658/5769 及所属进程已回收；退出时只读 quick_check 因关闭连接后无 WAL/SHM 打开失败，不代签该检查。保留原生 `origin-blocked.jpg` 与实际日志，不重建库。原 dev WAL 曾增长，原日志确认常驻应用重新读取/恢复原会话；未向原作品提交创作/采纳，未进行全库逐字哈希对比。
- 作者明确最新裁决：「可以用开发环境 你建一个新作品就行了 天然隔离啊」。不再为本次实际业务验收建库或用 fixture 直接写库。核旧 dev 00:20 启动早于 B91 最新编译；当前无实际模型执行、输入框为空，唯一历史 running 段早于旧进程启动。真实关窗 AX 缺关联证据，未重复点击；核实旧 launcher 归属后 TERM 正常收尾，现 dev.sh 重新启动当前代码（02:28），仅运行时配置切换至已在线的本地 Splash（local/Q5-PLE8），未保存模型偏好或密钥。原生新建唯一《B91 验收 · 青灯渡》，work `71cc7eb0-4e5b-4d22-ab46-e775c33f6ab9`，session `eb2b24df-3a20-44f2-8b93-be8a8cd01e63`。此作品及结果留作作者复核和后续同源验收；不擅自删改已有作品。
- 种子输入/必要等待实模证据：原生提交两章作者原文，`run_mxf1flla_8`。模型两次调用 register_author_content 漏掉有效创建语义而被拒；其后真实 ask_author 交付、独立 wait_for_author 提交，显示「需要你决定」「回复此问题」与独立补充/停止。用原生问题回复框明确允许创建并说明 mode=create / 整数章序 / 不传章id，原问题 answered，原 Run 继续，独立生成两份正文候选 `art_mxf1gu1j_1z`、`art_mxf1gupl_2c`，真实 model_response completed（20 canonical，7 次 Splash 请求）。候选正文与合成输入逐字一致；采纳前正式章数0；原生分别采纳后第1章《铜匣》86字、第2章《雨夜账册》89字正式 ACCEPTED、内容逐字一致。此为种子和实际等待/续行证据，不冒充连续至12章完成。初始工具拒绝需要在后续真实用例中区分模型选参与工具 schema/描述供给问题。
- 业务 A `run_mxf1iucz_ic`：原生发送预定人物档案目标，实际 read_chapter 1/2、read_archive characters、propose_character 三人，同一 Run 最终 model_response completed（12 canonical、4次 Splash）。三份候选独立交付、未采纳前人物档案0；原生采纳沈砚、赵衡，舍弃林棠。林棠档案角色称「药铺东家」超出原文，且摘要自身注明具体称谓未知，内容不能全部签 PASS；正式人物仅沈砚/赵衡，未给林棠写 canon。候选/状态/实际阅读供给通过，语义质量部分通过。观察到顶栏「本地模型 · 未连接」与真实后端健康及 Splash 成功生成矛盾，待核该运行时切换后的显示同步，不把顶栏当模型失败或掩盖体验缺陷。
- 本轮开发环境证据：仅按合成 work_id 导出实际 32 canonical/15 Interaction、11 条真实 provider 记录至 `artifacts/slice-verify/b91-stage5-20261209/dev-scoped-canonical-and-interactions.json`（SHA256 f98f08dfaebda2236b15dbb21605825e20713225e6e0d1df68652b7965013167）及 `dev-scoped-physical-requests.jsonl`（SHA256 7494e23fbea696c7e67496899f6a0d8d6424573fbe9a9b55fe4ab82a0de7a9ae）；实际原生截图 `dev-character-candidates.jpg`（SHA256 1bba0480f76efe929239d90a9a7e48b6d75fbfb7a6b28e6bb871a32bae8ac05e）。两 Run 都终态，无本作品活跃执行，受远程 launcher 600秒时限约束，主动 TERM 本次 owner 76606/76614/76644，job `wc_job_dvY2vj_85VhMZRRB` exit143 属主动资源收尾；独立核进程组/4657/5768/4658/5769 已释放、Splash 原 PID89914 仍运行。dev 主库保留，退出 WAL/SHM 自然回收，immutable只读核实际作品/两章/两人物/两 completed。未新增第二库或工作树、未修改生产代码、未提交推送。下次直接用现作品，复核林棠语义偏差，执行 B 关系盘点/C 第3–12章以及 D/E 和原 S4 缺证；避免重新生成种子或误签整个B91，保持 doing / NOT PASS。

**阶段5续验（2026-12-09 02:44–02:55，作者授权复用 dev 独立作品，HEAD 8594a3c9 + 阶段1–4 WIP）：**

- 实际环境：复用《B91 验收 · 青灯渡》work 71cc7eb0-4e5b-4d22-ab46-e775c33f6ab9、原默认会话 eb2b24df-3a20-44f2-8b93-be8a8cd01e63、两章正式正文与沈砚/赵衡档案，不重做种子、不新建数据库/工作树。前次已停止 dev，本次以现 dev.sh 和进程级 NOVEL_PROVIDER_DEFAULT=splash/本地 local/Q5-PLE8 启动当前源，顶栏正常，真实 Tauri AX 操作，不保存模型偏好或密钥；源差异 SHA256 987ecec7168adb9e71a7df6a410cdb4fbbe918a1ff7edce91854c45bd4202e1d 与上轮相同。
- B 人物关系盘点 `run_mxf1u8rv_4`：2次真实 Splash HTTP200、9 canonical、正常 model_response。实际补读人物档案，使用已供给的1/2章事实；正确识别林棠被舍弃，区分正文人物事实与正式人物档案，无额外候选或 canon 写入。三人关系/出处/未知有可用分析，但把未确认的留渡情况与林棠对记录的否认推成确定结论，内容部分通过；不改写原文以迁就模型，不将新读调用数当质量证明。
- C 核心执行 PASS：原生一次作者输入，`run_mxf1v9lz_1o8` 从18:45:58.251585Z 到18:47:19.824542Z（约82秒），11次真实 Splash HTTP200（10次 propose_prose 各1章、1次真实最终答复），26 canonical，completed/model_response/complete/stop。真实交付第3–12章10份，每章序唯一、10 artifact_id/10 source_tool_result_ref 均唯一，末次 TurnResult pending/resolved 空，不重发候选。第3章《原账的破绽》art_mxf1vgq6_1xv 在运行中18:46:24.099101Z由实际原生操作采纳，decision 726045fa-aa1e-4ed0-bf99-b2da74f04f8f；后继实际请求 pcall_mxf1w12l_3ak 的第59条消息含该精确 source_tool_result_ref call_dac99583432be6c454cffc31c60c05ba_0 与 ACCEPTED，模型继续交付第7章。最终正式正文仅1–3章，其余9候选待作者裁决；无擅自正式写入。未出现原8步截停、不因调用数人工延长。真实候选字符数439/465/474/550/467/519/550/594/605/705，均高于预定约200–400的目标区间；6/7/10章正文含「第1章」等创作元话语，个别措辞与线索仍需作者校对；末次总结首句「均为待采纳」与自身表格第3章已采纳不一致。上述是已证模型内容偏差，执行/交付/裁决证据不等于文学质量；保留9待采纳，不替作者通过或凑12章正式写入。截图 dev-continuous-run.jpg SHA256 7fb9a518abbd0456b0e04c7b110adbe3d046cc413b7f2cc1bc46ce6a00366e79（生成中截取，不能仅凭图认定全部完成）。
- D 原S4离开期间完成 PASS：同一作品原生新建会话6bd0a42a-fad9-4dbd-a0dd-bf558d41995d，旧会话EXITED。新会话只读线索核对 `run_mxf1zok8_674`（3次实模200，9 canonical，逐读第1–3章并核档案，无候选），18:49:39.619686Z实际切到旧历史 read_only=true，AX历史输入 disabled，随后仍观察原Run running，18:49:50.130253Z自然completed；返回新会话真实最终回复可见、输入可用、无停止/补充残留。截图 dev-return-completed.jpg SHA256 6eaf0b4470c4104393eb496027c2b6fd00b34d5587770e1425c85778ad691a07。原 S4 已证其他停止/补充/等待机制不盲目重跑。
- E 分页与连接：历史会话实际 HTTP cursor limit7四页 7/7/7/3，合并24条作者/助手 Interaction id 顺序与 DB 查询逐项相同，无重复或遗漏（30总Interaction含6 system，现产品不展示system）；不足默认30条可见消息，未触发原生更早消息按钮，不能代签真实桌面多页。连接故障在本轮自有 dev launcher 仅临时运行时 Splash 端点指向空闲4658，核无当前实际生成，不停共享模型、不改保存配置；原生短输入 run_mxf23ckt_9bj 实际连接拒绝（物理status0、4 canonical、failed/connection_refused），真实桌面明确提示「无法连接模型服务，请确认模型服务可用后继续。」，无候选、输入可继续。截图 dev-connection-refused.jpg SHA256 6676eeeed0c7106b9b2ee26a9298fbbd39d9141dcac2f14ae6eea9167f9ba704。故障owner wc_job_7vMlNihcLDg6qtE8 exit0、运行时端点恢复8000、health true、控制文件删除；后继原生短输入 run_mxf24pb1_9bx 一次真实200、5 canonical、completed「连接已恢复。」；旧失败不复活。连接终态反馈/恢复通过。实际故障时顶栏仍显示「本地模型」而未标未连接，源码 refreshProviderHealth 仅 boot 和设置保存触发，现本地 GET /models 健康口真实可探测，需核定终态/实际健康刷新职责，最小修复及真实复验，不为此加第二状态台账或轮询框架；不能把外部运行时配置切换当普通UI保存流程缺陷。
- 最终核账/收尾：本次新增5个Run（4 completed/1故意真实 failed）、18条实际模型调用记录（17 HTTP200/1连接拒绝），累计新作品7 Run（6 completed/1 failed）、85 canonical、36 Interaction、正式三章及两人物；本作品无 running/awaiting_author，另有原来旧作品历史running标记不归本次处理。仅按合成work_id保留 `artifacts/slice-verify/b91-stage5-20261209/dev-continuation-canonical.json` SHA256 01b83190b2c73ff2b2f38ecfcd3fb4702e236aa5931d17578e4036bd76eadd44、`dev-continuation-physical.jsonl` SHA256 73af7c4824954210b3ba7bdac85ca953448b0ed34a9a17fd32afff77bedd06f0、`dev-continuation-events.jsonl` SHA256 b0af0702fb562c964f1a10cdb5ce7a26330af43f4fd0dd32b3d7b66d0c465ae8；未导出其他作品或整库。核无本作品活跃Run/实际模型连接后主动TERM自有launcher79170/backend79181/desktop79212，job wc_job_TOq-DKk8ENNq0mYM terminal exit143 属正常主动收尾，独立确认进程组和4657/5768/4658/5769端口释放，原Splash89914/8000保留，dev主库保留、WAL/SHM自然回收，immutable只读复核真实数据与终态；前5阶段临时目录不存在。未新增库/worktree、不改生产代码、不commit/push。核心目标驱动机制已获实际端到端证据；剩余连接显示最小修复/实际多页证据及模型内容偏差按产品职责收口，避免反复跑已经通过的10章长任务。B91仍doing，不代签所有文学质量/原S4完整PASS。

**作者 dev 反馈：历史分页抢占阅读位置（2026-12-09，基线 `72a7810f`）**。实际加载更早交互后跳回最新，需要反复向上滚动。前一轮在当前 dev 会话 `c67f8a2e-2521-4fa0-99a6-1e862dd0eaaa` 只读核 30/30/30/30/8 共128条实际 HTTP 与 DB 逐项一致，跨会话游标404，作者确认原隔离误报；本缺陷为真实 UI 行为。根因 `ConversationTimeline` 依赖随 messages 变化重建的 previews，无条件 scrollIntoView 到尾部。Contract：07 §2.6 S1/S2、41 §4.2 阅读位置归作者；Invariant：历史 prepend 维持可见 Interaction 相对视口，只有底部跟随或明确导航意图才能移动到尾部，搜索只定位一次。Boundary/Consumer：现真实 Tauri 工作台 `WorkbenchScreen` → `ConversationTimeline`，前端局部滚动，不改 API、持久化、Agent、模型或作品。Proof/Acceptance Driver：现前端 typecheck/lint/直接产品测试及外部原生 AX/真实截图连续翻页，阅读历史期间生成/采纳/刷新与返回底部按实际可达操作验证；不增加验收感知逻辑。Exploration 不适用。已授权最小修复，原 S4 多页验收缺口按真实证据收口；未验证项保持 open，不代签 B91。

- 实现：现时间线以首个可见 interaction 的 viewport offset 作阅读锚点，layout effect 在绘制前恢复；底部附近跟随，加载历史明确退出跟随，发送新输入显式请求跟随，作品/会话/搜索位置变更重建局部视口；搜索只定位一次。未新增后端状态、依赖、验收数据或工作树。前端 typecheck、lint、既有 14 个测试文件 / 106 项测试通过（既有 SSR 与逻辑测试不覆盖真实滚动几何，不能代签该缺陷）。实际 macOS Tauri 窗口 AX 已观察到「加载更早消息」入口并尝试定位；随后截图确认作者正在实际创作，为避免抢占作者窗口停止操作，未触发翻页、未获取修复后锚点前后对照截图。状态：实现已落地、桌面专项验收未闭环；继续用有多页历史的验收会话验证连续 prepend、流式增长时历史阅读不跳、回到底部自动跟随及切换/搜索。\n\n**S4 当前 B96 后真实桌面业务补证（2026-12-08，基线 6680eb29）：** 与 [R19 本轮记录](B87-model-interaction-request-projection/R19.md#b96-后原生恢复采纳与运行控制合并验收2026-12-08-02080233基线-6680eb29) 共用一次明确授权的合成库和真实 Splash；实际采纳正文/舍弃人物、已提交事实刷新、阅读正文、运行中历史切换及返回同 run、补充要求中止旧 Provider 并由同一 run 完成新目标、真实停止与后继创作均通过。run_mxdltkyo_ec 在切换期间仍 running，返回 AX 恢复停止/补充；run_mxdlw6na_3vi 两条作者原话、旧 Provider cancelled 新 Provider completed；run_mxdlxd33_59n cancelled，run_mxdlyhpr_5cw 后继 completed。最终无 running 段，唯一正式正文与舍弃零 canon 写保持。实际受控 Job exit0，唯一库/辅助文件及进程已回收；后端日志等原件与限定判据见 R19，避免重复复制。离开期间完成（本次尝试在实际切换前已完成）、完整分页顺序、连接故障独立原生证据仍未取得，S4 仍 doing，不重跑已过控制/采纳链，不代签整体。

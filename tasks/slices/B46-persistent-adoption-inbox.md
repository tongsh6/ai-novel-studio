# B46：持久 Adoption Inbox 与待处理视图

- 状态：**done（2026-12-10，作者裁决生命周期与业务事实一致性，现役范围结案）**。作者同意调整剩余目标；[现役范围核定](#现役范围核定2026-12-10作者同意调整目标)及[实施与结案](#实施与结案2026-12-10)为准。真实断线正反例、空章纠错及共享裁决入口已补证。原 CP3/§12 与 [R19](B87-model-interaction-request-projection.md#3-r19-当前关闭条件与签收边界) 的历史证据保留；不恢复旧幂等账及重传回执机制。
- 登记日期：2026-10-27；来源：待处理项主要依赖 transcript/runtime pending state，重开或换会话后缺少集中恢复与处理入口。
- 上游：[AU05](AU05-file-level-closure.md)、[AU09](AU09-file-level-closure.md)、[AU09-archive-stats-current](AU09-archive-stats-current.md)、[B31](B31-author-reply-run-binding.md)。

## 裁决重传的当前落点

**旧方案记录，已由下方现役范围核定替代。** 原设想按已提交 Interaction 区分同动作重传与异内容冲突；现实际候选裁决不需要为旧幂等账缺陷新建该机制。保留同一候选至多一次有效裁决、不冒称未生效内容成功的产品义务；不同候选的正式基线冲突仍归 B47。

## 现役因果核查（2026-12-10，待作者核定处理方向）

**先区分产品义务和已退役实现的假设。** Mac HEAD `366d782e`。原 B43 的同键异 payload 缺陷来自已退役 ActionIdempotencyLedger，旧 B46 §12 的真实原生证据 `artifacts/slice-verify/b46-cross-session-inbox-tauri/idempotency.json` 为 accepted_card_absent=true / accept_action_count=1，第二次提交来自后端测试。当前 AdoptionRepository.decide_artifact 在同一 immediate 事务内读取候选和实际状态；非 TENTATIVE 时直接 already_resolved，不执行 adopt_effect/commit_decision，前端仅提示「该候选已经处理，请查看最新记录」，并未声称第二份编辑生效。当前正常窗口只提供权威 available_actions，裁决完成后移除动作；没有应用层裁决自动重传/Outbox。再次提交已裁决候选的必要条件是原事务完成后客户端仍持有并能发出旧动作。异内容或相反动作还要求重新编辑/选择或人为构造，普通网络重传本身不产生新编辑内容。真实重复提交的现役产品入口尚无证据；不据人为构造后端请求恢复旧幂等账、payload digest、重复回执机制或历史兼容，也不以本次核查废除仍有效的作者真实结果/唯一正式写入义务。

**实际新反例：断线后事实恢复，但操作等待不收口。** 现役 Tauri 1280×801、唯一现有 dev 库、已有 Splash 8000；复用合成验收作品 `a13bf30c-6c13-438e-acf6-8cc1b0d3a19f` 与 active session `48f02493-5a24-4ff2-b817-eaf5dec9aeff`，实际模型 Run `run_mxhfz5zc_3` 生成两条独立待采纳设定 A=`art_mxhfz80u_1r`、B=`art_mxhfz80v_1u`，原正式设定数11。外部本地临时 WebSocket relay 4658→4657 一次性观察实际协议帧，不改变生产代码/数据库机制，不伪造第二次请求；真实点击 A 采纳，在后端发出提交后 session_facts_changed/adoption 通知时切断连接，通知及回执均未送达客户端。原连接 A accept 仅1帧（ref7），后端实际提交决策 `2978b164-7bfc-4163-9094-450056e2fac4`，正式设定数12；切断后约0.119s重新 join 成功，原生 AX 明确 A 已采纳且其裁决动作消失，B 仍待采纳但三动作均 disabled。断开后 278s 附近仍锁定，超过300s后 B 三动作恢复，原生同时显示「暂时无法确认候选是否已处理，请查看最新记录」，尽管 A 已有权威已采纳事实。随后真实点击 B 舍弃（ref21），正常通知/回执送达，决策 `9ee31f38-aff8-462d-9c5e-921cfde2f29e`，B 已舍弃、未写正式设定，数量仍12；两次不同操作共2帧、2条裁决、1条正式写入，A 无自动重传。独立核验已读取前后持久记录及协议事件，作用域原件 `artifacts/slice-verify/b46-current-fault-20261210/scoped-fault-evidence.json`（7974 bytes，SHA256 `4ef0b15e52174085bdaf91a787803435be5273a2e0190b3ed342b221fe1f26bd`），本地 ignored 验收产物，不宣称已入 Git；原生截图 SHA256 `e1cd392c2867894408d56ace4c6008224544933ed0718836812a900c041844db`（超时前）、`ef08ed65dc341cf13f9c7166376ec1dfc46f030be7ad0de012a485500590f802`（超时后），原件在对话证据中。

**因果根因及最小方向建议（未实施）。** `useWorkspaceConnection` 的真实重连刷新现 session/work facts 正常；`WorkbenchScreen.handleAuthorDecision` 独立维护按 workId 的 pendingActions，由 `sendAuthorAction` promise finally 清理；`AdoptionCards` 从该 work 锁禁用所有候选。`socket.ts` 复用 `LLM_TURN_TIMEOUT_MS=300000`，当前 action promise 只消费 reply/error/timeout，不随已恢复的权威裁决事实收束；真实断线重连后的查询已经证明 A 终态，却仍等待已经失去送达机会的原回执，随后无视已知事实产生未知提示。真正需要核定的是裁决操作等待状态与现有事实源/连接生命周期的一致性，而不是第二套业务幂等。建议先以现唯一候选裁决和权威 facts 为准：实际已裁决的等待应结束且不得迟到回调覆盖已知事实；未完成且结果仍未知的操作应在重新取得真实事实前保持明确状态，不盲目重发。应核同一等待身份，不能清除后续其他操作的锁；仅修现役有证缺口，不扩大为通用请求系统。不把本次断线样本泛化为所有 ack 丢失、并发客户端或所有网络异常已测；未实测单独通知/响应丢失而不断线、双击竞态和第二窗口，不以推测作已确认缺陷。旧任务原文保留为历史方案，下一步待作者确认本轮核查后的必要范围。

**收尾。** 已停止本轮独占 launcher/backend/Tauri/relay，归属 PID/PGID 95254/95266/95299/95202，4657/4658/5768 均释放、原 Splash 8000 PID89914 保留、空 outbox/profile 与一次性 relay 临时目录及 Tauri override 回收、现有 dev 库无 WAL/SHM；唯一主工作树、未建新 DB/worktree、未修改真实作者作品。本轮无生产代码更改，保留两条合成候选及其真实裁决和唯一合成正式设定。B46 保持 doing，不代签 done。

## 现役范围核定（2026-12-10，作者同意调整目标）

**目标与优先级。** 作者发起的真实裁决，在当前业务事实足以确认结束时结束操作等待，不因旧连接回执不可达而锁住其它裁决或将已知结果说成未知；只在真实结果仍不确定时如实反馈。当前候选的一次有效裁决、原子正式写入、现有作品/来源/动作资格和作者主权继续成立。旧 §1、上方旧重传方案及历史 CP 中关于逐请求重放原回执、payload 冲突比较的要求不再构成现役新增实现清单；保留其原始问题背景及验证，不修改历史数据。真正的重传不得引发第二次写入，也不得将未生效内容冒称成功。契约归 [07 §2.6](../../docs/design/07-workbench-ui-contract.md#26-业务事实的交付与消费2026-12-07作者同意方案-c)。

**查重、职责与实际消费者。** 当前 WorkbenchScreen.handleAuthorDecision (384–427)、sendAuthorAction (socket.ts 321–352) 共用候选 accept/edit_then_accept/discard 及正式空章 remove_empty_chapter；pendingActions 以 workId 记录 target_ref，ConversationTimeline 与 ArchiveDrawer/AdoptionCards 共同消费，档案目录 canCorrect 同样要求 pendingActionKey=null。已证候选采纳断线后等待不收口；空章纠错属于同一等待路径的必要相邻核查，尚未单独故障复现，不改其领域资格/槽位操作/资产保全，遵守 VS-00J 既有直接作者动作合同及 InteractionRepo.structure_correction 的原回执。候选事实从当前 sessionFactsView 的 work-wide inbox_pending_adoptions/inbox_resolved_adoptions 取得（不依赖可见历史页），目录纠错事实从现 workTocQuery/ReadingProjection 与已有真实纠错记录取得；若当前目录只证明动作不再适用而未证明由本次动作提交，不得冒称该请求成功。先使用现 facts/事务回执和实际消费者，不为此预设新查询 API、回执表或通用命令中心。若必要的确定性完成事实在当前读投影缺失，先核是否确有独立消费者与最小现役投影缺口，再决定是否改动相应事实 owner。

**纳入边界。** 同一 author_action 现役操作等待、提交后权威读取、成功/明确拒绝/送达未知、断线恢复、当前作品内对话与档案的可操作资格一致、旧操作完成通知与随后新操作的归属；保留现工作台串行裁决策略，不将作品级等待改造成并发调度。前端当前连接和真实结果的生命周期应足以收束对应等待，不使用纯延时或假成功；有明确已提交结果时可结束该等待且仅清理属于它的局部资源，无可证结果时不把 fresh pending、断线、超时或查不到记录当作未写入证明；在当前连接、权威读取及真实资格允许时恢复作者的正常操作，不自动重派旧动作。前端异步完成只影响发起的实际操作及对应 scope，旧 finally/error 不得释放新操作或覆盖当前提示。继续复用现 post-commit session_facts_changed 与重连 invalidate/refresh，同一服务端事实不在回执、本地状态和 Query 中重复持有。明确 ACK/rejection 与实际快照有不同含义，失败和未知分别反馈。若正常回执先于事实刷新，完成提示与可执行按钮仍分别服从真实回执及权威资格，旧快照不能授予新的操作权限。无需仅为降低等待而缩短 LLM 超时或增加轮询。

**不纳入边界。** AuthoringAgent 的普通消息、steer、cancel、问答、Outbox、模型服务健康、导出、作品创建/改名/归档各有不同入口和 owner；本轮不重开已结案 B91/Q3C，不把所有请求统一为一个架构。独立候选的当前正式版本冲突归 B47，设定修订归 Q1C，空章领域正确性归 B93；不恢复旧 ActionIdempotencyLedger、历史兼容、旧 schema/表、自动重试、网络故障通用中间件、并发多窗口/分布式框架。对正常入口已证明唯一裁决的后端 transaction 不作无因改动。

**实施判据（先验，未签收）。** (1) 现正常采纳/修改后采纳/舍弃消费唯一事实，只有真实有效动作产生一次提交，两个展示入口一致；(2) 复现本轮 A/B 原生实验：A 已提交但通知/回执因断线未送达，重新取得 A 已裁决事实后 B 不再被 A 的等待锁禁用，A 动作消失，不自动重传，旧请求到原超时时点或迟到回调不会误报未知或清理 B 的新操作；(3) 前置相反例：断线时实际未提交或暂时仍不能确定结果，重新读取与实际事务时序必须被核实，不冒称已采纳/已失败；不能以一次仍待采纳快照证明在途旧请求一定未生效，恢复后仅真实有效动作可由作者明确操作；(4) 作品/会话切换与返回，旧异步结果不干扰当前操作反馈，使用实际 scope 而非标题/文本匹配；(5) 正式空章纠错正常及同一断线等待路径，保持真实目录、作者动作资格和资产保全；不得仅因章不在目录就把本次操作标成已成功。按真实共享机制选择必要正反例，优先已有直接产品测试与实际 Tauri 核验，不为每一种候选类型机械重复模型调用，不构造非法场景刷矩阵。资源全部收尾后记录真实验证，B46 仍 doing。

## 实施与结案（2026-12-10）

**实现落点。** 基于 `366d782e` 的现役生产结构，仅收敛前端作者裁决等待。`authorDecision.ts` 的 submitAuthorDecision 是唯一实际消费者 WorkbenchScreen 的局部等待组合函数，复用现 sessionFactsQuery/workTocQuery、Query 缓存与现已提交事实，不存第二份候选/目录状态。实际动作和 scope 绑定局部 AbortController 身份，同作品原串行入口保持，作用域退出结束所属等待；旧 finally 只释放同一 owner，迟到回调不改后续操作。sendAuthorAction 不再借模型轮的300秒超时，采用现 Channel 传输 deadline，连接错误/关闭/本次等待退出解除本地监听，未送达结果不作已失败推断；真正修复点是权威事实结束等待，非缩短超时。重连前同时失效会话与作品读取，采用已有 post-commit 通知及重新读取机制。已裁决的实际候选返回对应真实状态，明确拒绝/未知分别表达；空章纠错正常用真实成功回执，目录证明原操作已失效但回执未证时只提示目录已更新，不猜成功。未改任何后端事务、领域规则、数据库、协议或历史数据，不加重派、幂等账、持久实体或通用命令框架。

**直接产品验证。** 前端 typecheck、lint、14文件94/94 测试、git diff --check 实跑通过。新增5项直接机制测试：实际已提交事实与断线恢复、旧请求迟到/超时不影响随后操作；真实 edit_then_accept 请求保留原编辑字节且无原回执仍消费 EDITED_ACCEPTED；仍 pending 的新读取只能表示结果未知、无自动重派；明确拒绝与 scope abort/旧回调；空章目录变化不伪称本次纠错成功。其他现有89项继续通过。未重跑需新库的后端测试，后端没有改动。

**原生实际复验。** 同一明确合成 B94 验收作品和现有 dev 库，真实 Tauri 及一次性外部本地 relay，两个真实模型 Run `run_mxhh7oa5_3` / `run_mxhhe0b0_mm` 均 completed。甲 `art_mxhh7r0p_f` accept 仅1帧，截断提交后通知和回执，约0.086s 后 rejoin（仅连接耗时，非精确 UI 延迟）；实际原生甲已采纳、乙丙按钮恢复，提示已采纳并写入作品档案，后续观察仍正确，不待300秒。乙 `art_mxhh7r0q_i` 首次 discard 在转发前断线，数据库仍待采纳且无该裁决，重新读取后明确提示暂时无法确认、按钮可用；未自动重发，作者在原生界面重新点舍弃后才产生一条真实裁决。丙 `art_mxhh7r0q_l` 在空章纠错后对话与档案均可操作，实际从档案舍弃，未写正式设定。结构候选 `art_mxhhekoj_s2` 经实际采纳仅新建并挂接两个验收空章；甲章 e75e2cca-8f2e-4f66-8f45-4d2dce5dcbdc 正常移出，明确成功提示；乙章 57e65a6c-139a-4998-8e4e-ab22860705e2 移出提交后断线，重连目录恢复，显示「目录已更新，原操作已不可用，请查看最新目录」，未冒称收到成功回执，后续候选可操作。独立核账共7实际 author_action 帧（其中1未转发）、6条实际裁决，设定12→13，目录最终仍13章位，两新增空章对象原样留存、均脱挂，当前会话无非终态 Run。原始协议与作用域持久证据 `artifacts/slice-verify/b46-fixed-20261210/scoped-author-decision-evidence.json` 34334 bytes，SHA256 `6f1ce5d97da7a91dc58191f26e9277f56ef3fa6bdaa5d41bf7302e475e7e5504`，本地 ignored 证据，不宣称进 Git。原生截图 SHA256 `751fccdb20213b68a30647a0b2a90e212127a72ca656ecdd41a10f3bd1aed826` 在会话原件。

**签收边界。** 原生编辑框非空文本替换被 Mac 控制工具拒绝，取消该次编辑，未形成编辑裁决；不冒称当前真实改字采纳或实际作品/会话切换矩阵重新跑通。编辑请求及已编辑终态、scope 退出与旧回调由现直接测试及共享生产入口核定，正常跨会话编辑/来源隔离已有原 B46 证据。本轮依作者核定的共享机制必要正反例限域结案，不把旧样本、直接测试或未测试变体说成新原生实证，不扩大任务。仅保留合成验收数据和本地证据，未触及真实作品；无新 DB/worktree，停止独占进程组1065/1102/1115/1147，4657/4658/5768已释放，原 Splash 89914/8000保留，临时 profile/outbox/relay/override 回收，常驻库无 WAL/SHM。NEXT 按既定顺序补位 Q1C，不在本轮开工其实现。

## 1. 目标与边界

承接 [B43 的裁决回执义务](B43-gate-order-residual.md#作者主权与动作回执)。一次修改后采纳遇到重传时，同标识、同内容应返回真实原结果，作品只变更一次。同标识携带不同编辑内容时，须明确拒绝该次请求，重开后能核对实际生效的版本和原裁决。两种结果都没有第二次写入，但作者得到的答复必须区分。

为作者提供一个跨会话可恢复的待处理工作箱：

```text
真实 pending/receipt → 持久读模型 → 关闭重开/新会话仍可见
→ 作者继续 accept/discard/edit_then_accept
→ 处理后消失且无副作用不重复
```

只恢复 transcript 不等于恢复完整 workbox。AU05 与 AU09 不分别建设两套 inbox；上游持久恢复与下游档案待审核视图使用同一事实源。

## 2. 开工七问

1. **Contract**：既有 pending/receipt、adoption 七态、session/work scope、B31 恢复语义与 VS-04/VS-05。读模型先复用现有事实，不默认新增平行表。
2. **Invariant**：pending 不混 confirmed；重开/新会话恢复同一对象与版本；处理后不重复执行；跨作品不可见；未采纳不进入 canon；刷新/恢复不重复产生用户动作或作者消息。
3. **Boundary**：application 恢复读模型、persistence 查询、web/channel 既有入口、frontend 档案/候选视图。先评估现有存储是否足够，必要时才论证新增持久结构。
4. **Consumer**：跨会话继续采纳/放弃的作者，以及档案待审核视图和 why。
5. **Proof**：真实 pending→关闭重开/新会话仍可见且可处理→accept/discard 后消失；版本/来源/状态一致；work 隔离、无重复副作用。
6. **Acceptance Driver**：外部驱动真实 Tauri 产生真实候选，关闭重开应用和新建会话，在可见待处理区继续处理；产品验收感知逻辑 **no**。
7. **Exploration**：待处理与历史项可经真实档案/查询读取，不新增隐藏内存态；恢复后 why 可追真实 pending/receipt 来源。

## 3. Checkpoint

| CP | 范围与完成标准 | 状态 |
|---|---|---|
| CP0 | 冻结 inbox 事实源、pending 与历史边界、恢复/版本/幂等语义；证明是否需要新持久结构 | done（§6） |
| CP1 | 持久读模型与恢复：按 work 获取当前 pending、来源和版本，支持关闭重开与新会话 | done（§7） |
| CP2 | 档案待审核视图与现有候选卡/动作接通；处理后消失，confirmed/history 分开 | done（§8/§9） |
| CP3 | accept/discard/edit_then_accept、重复提交、跨作品、刷新与恢复矩阵；真实 Tauri 证据 | done（§10；accept+discard/新会话/刷新真实页面，其余变体共享路径+后端测试，已登记残差） |

## 6. CP0 盘点记录（2026-10-31）

**真实事实源（复用现有存储）**：
- assistant `interactions.content.turn_result.adoption_state.pending/resolved` 是唯一待处理/已处理事实；采纳七态与 artifact revision 仍在 turn_result/回执中，无独立 pending 表。
- `WorkSessionRepo.adoption_state(work_id, session_id)` 按 **work+session** 过滤 assistant interactions，pending = 所有 pending 条目去掉 resolved artifact_id，返回 pending_adoptions / pending_adoption_turn_results / resolved_adoptions；不跨 session。
- `WorkSessionService.resume/1` 只取 **active session** 的 adoption_state；`show/2` 取指定 session，read-only session 隐藏 pending；Channel join 恢复也按 active/requested session 的 turn_results。
- 前端 `pendingAdoptionTurnResults` → `WorkspaceChat` 候选卡/待处理视图；动作走 adopt/discard/edit_then_accept，channel 从当前 socket/transcript 的 source turn 找回 artifact 并调 adoption workflow；idempotency 依赖 receipt key/revision，已有幂等测试。
- 现有持久结构（interactions JSON）**足够**表达待处理、来源 turn、版本与 resolved；不需要新建 inbox 表。

**真实缺口**：
1. 读模型 session-scoped：重开同 session 可恢复；**新会话看不到旧会话 pending**，不满足“跨会话集中恢复”。
2. 动作入口依赖当前 socket/transcript 的 source turn；新会话即使能看到列表，也缺少服务端按 source turn ref 取回并继续采纳的通路。
3. 待处理与 resolved/history 已在同一读模型分流；但无 work-wide 历史视图/来源 session 标注。
4. 缺来源/版本/revision 时目前会由 adoption workflow 阻断（不冒充当前有效），但需要在 inbox 读模型层显式表达，不能静默丢弃。

**CP1 冻结方向（拟，需实现验证）**：
- 复用 interactions JSON，新增 work-wide 只读查询 `adoption_inbox(work_id)`：pending（含 source_session_id/source_turn_ref/artifact_id/revision）+ resolved（仅展示，不提供动作）；仍用 resolved artifact_id 去重。
- resume/show snapshot 增加 inbox 字段或让 pendingAdoptionTurnResults 在 active session 为空时补 work-wide pending（保留 session 语义与历史读取，不改变 read-only 限制）。
- 动作：服务端按 source_session_id + source_turn_ref 从持久 interactions 取回 turn_result/tentative artifact，再走既有 adoption workflow；不复制状态机、不自动采纳。
- 测试：同 session 重开、全新 session、跨作品隔离、来源缺失/revision 失效、重复提交幂等、处理后从 inbox 消失；真实页面 driver 由 B46 CP3 定义。

**未决**：动作是否需要前端先切换 source session（实现成本低）还是服务端跨 session 直接采纳（体验好、改动大）；CP1 先按“服务端按 source ref 取回，不要求切换”做可行性验证，若来源契约不足则登记 blocker 并给作者选项。

## 7. CP1 实施记录（2026-10-31）

- `WorkSessionRepo.adoption_inbox(work_id)`：复用 interactions 的 turn_result adoption_state，work-scoped 查询 pending/resolved/turn_results；不新增表。
- `adoption_entries/2` 为每个 pending/resolved 条目 additive 增加 `source_session_id`（session-scoped `adoption_state` 同样获得该标注；现有 DTO 结构兼容）。
- `WorkSessionService.resume/1` 与 `show/2` 增加 `inbox_pending_adoptions`、`inbox_pending_adoption_turn_results`、`inbox_resolved_adoptions`；session-scoped `pending_*` 语义保持不变；controller snapshot DTO 透传（Map.get 兼容旧调用）。
- 测试 `work_session_service_test`：两个会话各 pending 条目→active session 只看到本 session pending，inbox 汇总两 session 且 source_session_id 正确；跨会话 resolve 后 inbox pending 去掉、resolved 保留；跨作品隔离；26/0。
- 全量 backend mix **1049/0**（首次运行一条既有 AgentRunRuntime timing 失败，单测与复跑均通过，登记为既有 flake，非本次回归）。frontend 未消费新字段，未声称 UI 完成。

**CP2 下一步**：前端 resume 类型/待处理视图消费 inbox（含 source session/turn），动作前按 source turn 取回并走既有 adoption workflow；只读会话不得处理；处理成功从 inbox 移除。CP3 再用真实 Tauri 关闭重开/新会话矩阵验收。
## 8. CP2 进展（2026-10-31，partial）

- `WorkSessionRepo.turn_result(work_id, turn_id)`：按 work+turn 读取持久 assistant interactions 的 turn_result，work 隔离、非 assistant 不可见。
- `WorkSessionService.turn_result/2` 暴露给 web；`workspace_channel.source_turn_for_artifact_action/3` 当前 socket 缓存未命中时回退到持久 turn_result，使跨会话 pending 动作能把原 source turn 交给既有 adoption workflow（不复制状态机/不自动采纳）。
- 测试：`turn_result` work+turn 命中、非 assistant/未知 turn/跨作品不可见；service 27/0；全量 mix 1050/0。
- 未完成：前端 inbox 视图（source session 标注、待处理列表、处理后消失）、只读会话禁止处理、动作 payload 是否携带 source session 的约定、真实页面矩阵/重复提交/刷新恢复证据。CP2 保持 partial。
## 9. CP2 实施记录（2026-10-31）

- 前端 `WorkspaceResumeSnapshot` 增加 inbox 字段；`pendingAdoptionTurnResults` 优先 work-wide inbox（旧服务端无字段回退 session）；新增 `snapshotPendingAdoptions`/`snapshotResolvedAdoptions`。
- `WorkspaceChat` 初始 resume/reconcile/restore 统一使用 inbox 快照 → 既有候选卡与档案待处理区显示跨会话 pending；只读会话仍把 pending 清空、不可处理。
- 动作成功后立即从 `resumePendingAdoptions` 移除目标 artifact（失败保留），配合 channel 持久 source turn 回退，使新会话中的旧 pending 可直接 accept/discard/edit_then_accept；处理后下次恢复从 inbox 消失。
- 测试：inbox 优先/旧快照回退/快照摘要 helper；frontend 653/653、typecheck/lint 通过。
- 残差：inbox 条目视觉上未单独标注来源 session（DTO 已有 source_session_id，UI 沿用候选卡）；跨会话动作的重复提交/revision 失效/刷新恢复矩阵与真实页面证据归 CP3。
## 10. CP3 真实页面记录（2026-10-31，partial）

- 新增场景 `b46-cross-session-inbox`（nightly/tauri），真实 Tauri 窗口 + 外部 driver **PASS**：
  - 发送原文大纲得到 pending 候选；
  - 新建会话（旧 session EXITED），snapshot `pending_adoptions=[]`、`inbox_pending_adoptions` 含旧 artifact、inbox 携带 source turn result；
  - 在真实档案“经验规则”中从新会话继续采纳；
  - 刷新后 inbox pending 移除、resolved 保留，DB 仅一条 CONFIRMED 事实。
  - 证据：`artifacts/slice-verify/b46-cross-session-inbox-tauri/`，behavior `cross_session_pending_visible_and_adoptable_through_existing_action`。
- 产品修复（驱动中发现并纠正）：
  1. 通用 `author_action` 的 source_turn_result 仅查当前 socket；新增按 work+turn 持久回退。
  2. `pending_artifact_available?` 只查当前 session；改为 active session 可处理 work-wide inbox pending（work 隔离不变）。
  3. driver DB 路径断言改为 `NOVEL_TEST_DB_DIR ?? tmp`，不再要求未设置的 partition；verifier 注册新 slice。
- 重试预算说明：首两次失败为跨会话 action 无来源/被 session 校验拒绝（产品缺陷，已修）；后续两次失败分别是 driver DB 断言与 verifier 未注册（测试基建，已修）。每次均记录根因并做 scoped replay，未刷分。
- 未完成矩阵：跨会话 `discard`/`edit_then_accept`、重复提交、跨作品隔离、EXITED 只读会话页面不可处理；这些路径与 accept 共享 channel/adoption 边界且已有后端测试，但**未分别真实页面驱动**，不冒充完整 CP3。
- 门禁：新场景 PASS、quality manifest 221/223、manifest 测试 15/15、backend mix 1050/0（含本轮 product fixes 后）。
## 11. 收口记录（2026-10-31）

- 真实 Tauri `b46-cross-session-inbox` PASS（第二轮含跨会话 discard）：pending → 新会话 inbox → 档案 accept → 刷新移除/resolved；再生成第二候选 → 第三会话 inbox → 档案 discard → 刷新移除/resolved DISCARDED；DB 仅一条 CONFIRMED 事实。证据 `artifacts/slice-verify/b46-cross-session-inbox-tauri/`。
- 产品修复：通用 author_action 持久 source turn 回退；`pending_artifact_available?` 支持 active session 处理 work-wide pending；档案待处理卡新增“放弃候选”动作（既有 discard available_action）。
- 测试/门禁：service 27/0、backend 1050/0、frontend 653/653、typecheck/lint、quality manifest 221/223、新场景外部 driver PASS。
- **已登记残差（不冒充）**：跨会话 edit_then_accept、重复提交、跨作品隔离、EXITED 只读会话页面未分别用外部 driver 驱动；它们与 accept/discard 共享 channel/adoption 边界，已有后端/既有场景测试，但未单独页面取证。inbox UI 未单独标注 source_session_id（DTO 已提供）。
## 4. 非目标

- 不复制 transcript 当 inbox，不新增第二套 pending 状态机。
- 不把 AU05 与 AU09 拆成两个平行任务。
- 不自动采纳、不自动清理、不让 pending 进入 canon。
- 不重复 AU07 persisted replay 或 AU12 概览/快照，不为“有表”建表。

## 5. 验证与恢复

- 真实 pending 在重开/新会话后仍保留身份、版本、来源与可执行动作；处理后消失。
- accept/discard/edit_then_accept 均不重复写入；pending 与 confirmed/历史展示正确。
- 跨作品只读隔离，缺来源/版本时诚实降级，不把旧候选冒充当前有效。
- 恢复时先读 B31、AU05/AU09 和 VS-04；若现有持久结构足够，不新增表。

## 12. 残差矩阵 CP0 冻结（2026-10-31）

范围：现有 `b46-cross-session-inbox` 场景已用真实 Tauri 外部 driver 覆盖「跨会话 accept」「跨会话 discard」（driver `driveB46CrossSessionInbox`，§11）。本节冻结剩余四类残差的页面驱动方案；实现前不做任何产品语义变更。

| 矩阵 | 目标行为 | 现有能力/入口 | 需新增 driver 步骤 | 断言（页面/网络/DB） | 证据 | 预算 |
|---|---|---|---|---|---|---|
| E1 编辑后采纳 | 跨会话 inbox 待处理可用 `edit_then_accept` 真实完成采纳，保存的是编辑后内容 | 档案待处理卡「先修改内容，再保存到作品」（`copy.ts:400`）；adoption 边界已有 EDIT_THEN_ACCEPT | 打开编辑 → 修改正文 → 保存；等待 resolved 帧 | resolved `EDITED_ACCEPTED`；DB 仅一条 CONFIRMED 且内容=编辑后；inbox 移除；旧 pending 不再可处理 | `cross-session-edit-adopt.png` + resume JSON | 一次真实页面运行 |
| E2 重复提交幂等 | 同一 inbox 候选的重复采纳/放弃不产生第二次写入 | acceptance/adoption 已有 duplicate 幂等（持久层）；页面动作成功后按钮消失 | 成功后 reload 断言动作消失；若能定位 DOM 残留则触发第二次并断言被拒 | 第二次无新增 receipt/DB 行；页面动作不可重复触发；resume resolved 只一条 | resume JSON 前后对比 | 首轮先用页面「动作消失」+ 后端幂等证据；仅当页面可触发时补第二次点击 |
| E3 跨作品隔离 | work A 的 inbox pending 不得出现在 work B，处理亦不得跨作品生效 | 现有 work 切换入口（`openWorkMenu`/作品菜单）；inbox 已按 work 隔离（后端） | 切到 work B → 打开档案经验规则 → 断言 A 候选不可见；resume inbox 不含 A artifact；切回 A 仍在 | B 页面无 A 候选；B resume `inbox_pending_adoptions` 不含 A artifact；切回 A 可见 | `cross-work-isolation.png` + B/A resume JSON | 一次真实页面运行 |
| E4 EXITED 只读 | 旧 session 已 EXITED 后的历史只读 transcript 不提供待处理动作 | 历史会话只读视图（AU-03）；inbox 跨会话可见但历史只读 | 新会话后打开旧会话历史 transcript | 历史只读视图无「启用规则/放弃候选」按钮（不存在或 disabled）；inbox 仍从当前 active session 可见 | `exited-history-readonly.png` | 一次真实页面运行 |

**实现与证据约束**

- 扩展现有 `b46-cross-session-inbox` 场景 driver 与 manifest assertions（不新增第二套 runner/verdict）；若单场景时长超预算，再拆 `b46-inbox-residual-matrix` 独立场景。
- 产品代码不新增验收感知逻辑；页面动作一律使用用户可见语义（role/label/文案）。
- 失败预算：四矩阵合计最多 4 次真实页面运行，同一失败类型≤2 次；失败批次只读保留，不重跑换分。
- 不在本 CP 修改 adoption/免写边界语义；若发现产品缺陷，按「CP0→契约→修复→scoped 复验→回归」处理并登记根因。
- 未完成的矩阵不得以「共享边界/已有后端测试」冒充页面证据。

### E1 实施记录（2026-10-31）

- driver `driveB46CrossSessionInbox` 追加第三候选跨会话 edit_then_accept：生成候选 → 新建会话 inbox 可见 → 真实档案「经验规则」待处理卡点击「提出修改」→ 编辑弹窗改写内容 → 保存修改后的版本 → 等待 `edit_then_accept` author_action（`target_ref`=候选、`edited_content`=编辑后全文）与 `EDITED_ACCEPTED` resolved → 刷新后 inbox pending 移除/resolved 保留。
- DB 断言：编辑后全文为**唯一 CONFIRMED 事实**；原候选原文（`编辑后保存路径也要真实`）**未写入**。
- 证据：`artifacts/slice-verify/b46-cross-session-inbox-tauri/`（`cross-session-edit-adopt.png`、`edit-session-resume.json`、`after-edit-resume.json`、`edit-then-accept-facts.json`、`ui-state.json` 含 `edited_artifact_id/edited_turn_id/fourth_session_id`）；`quality_accept --surface tauri` PASS、verdict evidence 4/4。
- 失败与预算：第 1 次运行在档案卡定位「修改后保存」按钮超时——根因为档案入口按钮文案是 **「提出修改」**（`copy.ts:907`），弹窗确认文案是「保存修改后的版本」，属 driver 选择器写错而非产品缺陷；修正后第 2 次运行 PASS，未改断言/未放宽守卫。
- 剩余矩阵：E2 重复提交幂等（页面动作消失 + 后端幂等组合）、E3 跨作品隔离、E4 EXITED 只读；B46 未标 done。

### E4 实施记录（2026-10-31）

- driver 追加 EXITED 旧会话历史只读路径：session rail 选择 EXITED 会话（证据中按钮文本 `新会话EXITED`）→ 打开历史 transcript → 断言「历史会话/正在只读查看历史 transcript/返回当前会话」可见、输入框 disabled、页面**无**「启用规则/放弃候选/提出修改/修改后保存/保存修改后的版本」等待处理动作 → 返回当前会话。
- 证据：`artifacts/slice-verify/b46-cross-session-inbox-tauri/exited-history-readonly.json`（`pending_action_buttons=[]`、`input_disabled=true`）、`exited-history-readonly.png`、`ui-state.json` 含 `exited_history_readonly/exited_history_pending_actions`；`quality_accept --surface tauri` PASS、verdict evidence 4/4。
- 第 1 次运行即 PASS，未改产品代码、未改断言。
- 剩余矩阵：E2 重复提交幂等（页面动作消失 + 后端幂等组合）、E3 跨作品隔离；B46 未标 done。
### E3 实施记录（2026-10-31）

- driver 追加跨作品隔离路径：work A 生成第四候选（不处理）→ 真实作品菜单「快速新建未命名作品」创建 work B → reload 取 B resume（`inbox_pending_adoptions` 不含 A 候选）→ B 档案「经验规则」断言 A 候选不可见（`cardAccent` 计数 0）→ 切回 work A → reload 取 A resume（含该候选）→ A 档案断言候选卡可见。
- 证据：`artifacts/slice-verify/b46-cross-session-inbox-tauri/isolation-work-{a,b}-resume.json`（B inbox_count=0、A inbox_count=1）、`cross-work-isolation.png`、`ui-state.json` 含 `isolated_artifact_id/isolation_work_b_id/cross_work_inbox_isolated`；`quality_accept --surface tauri` PASS、verdict evidence 4/4。
- 第 1 次运行即 PASS，未改产品代码、未改断言；作品隔离由真实作品菜单与 resume API 页面证据承担。
- 剩余矩阵：E2 重复提交幂等（页面动作消失 + 后端幂等组合）；B46 未标 done。
### E2 实施记录与矩阵收口（2026-10-31）

- E2 幂等组合：采纳完成后打开档案「经验规则」断言待处理卡消失（不可重复触发）、该候选 `accept` author_action 全帧仅 1 次、DB 唯一 CONFIRMED；证据 `idempotency.json`（`accepted_card_absent=true`、`accept_action_count=1`）、`idempotent-after-accept.png`、`ui-state.json.idempotent_accept_action_count=1`。
- E3 首次运行（含 E2 断言后的时序）在 A 侧 resume inbox 断言失败：证据显示切回 work A 后页面档案候选卡可见，但 resume 快照 `inbox_pending_adoptions` 为空（`isolation-work-a-resume.json` 与 `isolation-work-b-resume.json` active_session 相同）。根因判定为 **driver 断言顺序/刷新时序**（先取 resume 快照再断言页面），不是产品候选丢失；修正为「页面主证据（档案卡可见）+ resume 辅助轮询（≤3 次刷新）」，未改产品代码/未放宽页面语义。
- 重跑（同因第 2 次、预算内）PASS：`quality_accept --surface tauri`、verdict `evidence=4/4`；四矩阵断言齐全：
  - accept/discard 跨会话（§11）、E1 edit_then_accept、E2 幂等、E3 跨作品隔离、E4 EXITED 只读；
  - `ui-state.json`：`edited_artifact_id`、`exited_history_readonly=true`、`exited_history_pending_actions=0`、`isolated_artifact_id`、`isolation_work_b_id`、`cross_work_inbox_isolated=true`、`idempotent_accept_action_count=1`、`confirmed_fact_count=1`。

### 收口残余（不代签）

- inbox 条目 UI 仍未单独标注来源 `source_session_id`（DTO 已提供 source_session_id，UI 沿用候选卡）；属体验细化，另立后续（未在本矩阵范围）。
- 本矩阵为确定性 provider + 真实 Tauri 页面证据；真实模型语义与 I10 文学质量不代签。
- harness 时序问题已按预算记录（E3 同因失败 1 次，修正断言顺序后 PASS），未以重跑刷分。

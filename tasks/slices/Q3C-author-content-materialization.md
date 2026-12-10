# Q3c 作者内容物化：候选的第二合法来源（作者字节直达采纳链）

- 状态：**done（2026-12-10，现役原文登记的来源校验及真实采纳闭环）**。B93 REV-03 已实现现役机制，本次独立复核与补证未发现需新增实现的问题。2026-08-31 原架构证据保留，当前结案依据见[现役结案](#现役结案2026-12-10)。
- 类型：D8 病灶收口第三刀（R1，`docs/design/notes/2026-08-30-stage-session-archive-loop.md` §5 根 1：
  作者主权倒挂——写入大门只放模型的东西）
- 上游：Q3a 拦矛盾动作（d4443b57）、Q3b 给缺口诚实出口（5fb452c6）；本刀让「作者
  提供的内容」本身可以走进采纳链——capability_gap 的「最近路径」从口头引导升级为
  真候选在场
- 队列：NEXT Q3c（用户 2026-08-30 批「按顺序开始执行」）

## 原件到候选的绑定

当前实际协议以 [UA-01 的 B93 REV-03 原文登记契约](../../docs/design/contracts/UA-01-unified-agent-run-loop-contract-pack.md) 为准：`register_author_content/v4` 明确来源及选段，AuthorContentTool 核实际 RequestIR 供给和同作品同会话真实提交，AuthorLiteral 确定性复制字段原字节，AdoptionRepository 在同一裁决事务中复核来源及原候选内容后实际采纳。模型普通提炼/创作仍走 propose；模型不能自行赋予 author_verbatim 身份。作者明确编辑后的文字及其裁决独立保全。不得恢复旧全文限定、旧寻源锁定或多阶段登记实现。

## 现行原文登记

**历史缺陷（2026-12-08，已由 B93 REV-03 修复，保留原反例）。** 愿景 §2.2 赋予作者将自己写的文字原样存档的权利。当时主 Agent 从模型工具调用接收 `payload`，`register_author_content` 将其中内容标为 `author_verbatim`。在 `f448832d` 直接调用生产入口，使用同一条带来源的作者消息和同一份实际选出的请求窗口，作者原句“把这句设定存档：河水向东。”与改成“河水向西。”的工具参数均得到标为作者原文的待采纳设定。该核对使用合成文字，未启动 Repo；真实作者是否曾采纳误标旧内容未知，不以此引入历史兼容。[愿景](../../docs/design/00-vision-and-engineering-roadmap.md) · [生产工具](../../apps/novel_application/lib/novel_application/agent_tools.ex) · [主 Agent 调用入口](../../apps/novel_application/lib/novel_application/authoring_agent.ex)

现役验收目标：当前或合法完整回查的真实作者原文逐字成为候选，改写、缺失或错误来源的文字不能取得该身份；作者仍可明确编辑后采纳，普通模型创作保留模型来源。真实桌面登记指定设定，对照输入、候选与正式档案。独立的 M18 模型理解失败和复验条件仍由 [B27](B27-systematic-prompt-and-intent-integration.md#2026-12-04-r08-限域结案后的模型语义残余承接) 维护。

**B91 实际验收补充样本（2026-12-09，待本任务核定）**：`run_mxf1flla_8` 中模型两次 `register_author_content` 因未正确选择新章创建语义被真实工具拒绝，询问后收到作者明确 mode=create、整数章序及不传 chapter_id 的指示，再生成两份与原文逐字一致的候选并经作者采纳。这证明真实纠错/等待链有效，不证明现有登记工具已机械绑定作者原字节。沿本任务原责任核 `register_author_content` 与 `propose_prose` 的 schema/描述、实际供给及来源准入，区分工具表达与模型选参，不为一次语义失误增加重复工具或固定确认。原件见 [B91](B91-agent-turn-step-execution.md#目标驱动执行与固定步数退出2026-12-09作者裁决)。

## 现役结案（2026-12-10）

**产品义务有效，原任务缺陷已解决，无必要继续研发。** Mac 主工作树 `c7987504`，项目仍处于未发布研发阶段。沿 [B93 REV-03](B93-nonlinear-authoring-coordinate.md)、UA-01、VS-00L 与真实代码重新核定：`afee6abb` 已引入 AuthorContentTool/AuthorLiteral 与同一 AdoptionRepository 裁决入口，无需独立原文 registry、旧 AuthorContentRegistration 或额外模型判定轮。`author_source` 证明来自已提交的同作同会话原文及实际选择范围；`exec_propose` 从自由模型入参移除自报来源元数据，仅由可信来源生成 author_verbatim。`decide_artifact` 在现 immediate 事务调用 `verify_author_source`，核原文身份/hash/字段 span 后才采用或显式编辑，正式设定正文不 trim；无证旧数据不兼容、不迁移、不自动删除，模型提炼/结构大纲沿普通提案职责。开工七问已沿现契约核定：Contract=UA-01 v4/愿景§2.2；Invariant=真实来源字节/作者裁决/无提前正式写入；Boundary=现 Application/Domain/Persistence；Consumer=真实 Tauri 和正式设定；Proof=下述独立直接产品测试及实际数据库字节；Driver=真实 Tauri；Exploration=复用实际 RequestIR 及完整历史回查，不新增材料。

- **独立无库验证：** `MIX_ENV=test mix run --no-start -e 'ExUnit.start(); Code.require_file("apps/novel_application/test/novel_application/author_content_tool_test.exs")'`，4 tests / 0 failures（seed859550）。验证原文多段/CRLF/Unicode/空白准确保留，拒绝错误/缺失来源、自由生成文本、重复引文、非法UTF-8边界，普通提案不能伪造 origin/proof；结构字段/局部替换及历史完整页资格通过，partial/助手转述拒绝。本轮未建立测试库或重跑全量集成，负例为现役直接产品机制证据，不冒称已通过每个真实数据库失败场景。
- **真实模型与原生采纳：** Mac Tauri 1280×801、既有 dev 库，独占临时 profile `q3c-20261210`、现有 Splash；复用明确合成的 B94 验收作品 `a13bf30c-6c13-438e-acf6-8cc1b0d3a19f` 与当前会话 `48f02493-5a24-4ff2-b817-eaf5dec9aeff`，不写真实作者作品。实际 UI 输入逐字登记要求及指定文本「灰港验收：渡钟  每隔七息响一次。」（含两个连续空格）；Run `run_mxhey8n3_3` completed/model_response，7 canonical；真实模型调用 `register_author_content` 选择对应 `author_input:message_adcb45d5-e944-4065-bceb-d6c233116443` 及 exact quote，payload 仅含 category。真实候选 `art_mxheyb2c_f` TENTATIVE、author_verbatim、source byte span [204,251)，原消息 `58b867f6-f384-4df4-8ae5-98bfe1f9da9a` SHA256 `1804d23de77b80de1685e8dbd5671016bcaedc3974132e43b026916673761508` 与 proof 一致；采纳前合成作品正式设定数10且该文字尚不存在。真实原生点击采纳后，候选 ACCEPTED、决策 `174ed0e7-827d-4617-8d50-45bf078c3c9f`、实际 `memory_id=40bcc566-c425-4f40-bcec-e41f4d06c660`，正式设定数11，CONFIRMED/AUTHOR_CONFIRMED。独立 SQLite 只读核原消息指定字节==候选==正式设定，SHA256 `c6afd6b78f32659c515d86c080f3adaca60cb0c982f5a2e6f2483d833279c0f4`。只新增一条合成设定，不自动采纳。作用域证据 `artifacts/slice-verify/q3c-current-20261210/scoped-author-registration.json`（13490 bytes，SHA256 `6f481f712916de5c4ab2c96901606436f12354b0e8240b6eab6439e443f66839`），包含原始 Run、7 canonical、4 Interaction 与该正式设定，不复制整库。真实窗口采纳前截图 SHA256 `92fdefea86fbdc7844c596a0d970fad8b6e1484e9516d591ff764f417f4df566`，采纳后 `55b195f3772bde153c6a625e5a307583159b98b5ff8b1cfaadf4c2c8e06bc72a`（会话内原件，不宣称已导入仓库）。
- **范围与收尾：** 模型末尾额外提示原作品待写第14章，并非作者这次登记要求；未形成附加候选/正式写入，属于既有 B27/P1 的语义与体验观察，不为此在 Q3C 添加固定语义拦截器或判断轮。真实历史来源、修改后采纳的现规则沿直接测试/事务代码核定，本轮桌面仅实测当前来源直接采纳，不代签 B46 的重传/冲突、B27 的 M18、B92/P1 的文学语义质量。启动 Job `wc_job_FT2Xu0wlZLejMVu1` 因主动 TERM 收尾 exit143，已核本次进程组90857/90867/90897全部释放、临时配置与空 outbox/profile回收，4657/5768空闲，原 Splash PID89914/8000保持，常驻库无 WAL/SHM，唯一主工作树。无新生产代码、数据库、worktree或兼容层；保留上述单条合成验收数据及原始证据。Q3C 现役义务结案，NEXT 按既有顺序补位 B46，尚未实施其修复。

以下 2026-08-31 旧方案及原证据仅为历史，不能作为当前重新实施或兼容清单。

## 0. 核心设计（字节纯度 + 作者主权）

作者说「把这份大纲存档为作品设定」时，判断①置结构化信号
`author_content_registration=true`（模型判定，非关键字），应用层**机械构造**
待采纳候选：

- **body = 作者消息全文字节**（不经模型重写、不切分、不清洗——指令前缀等杂质由
  作者用既有 edit-then-accept 链自行修剪，编辑权本就在作者；系统不代切是因为
  任何代切都是「经手」）
- title = body 的字符前缀（≤24 字，机械派生）；rationale = nil
- item.provider_call_ref = `author_input:<turn_id>`（结构化来源 ref，语义诚实）
- artifact_type = `world_setting`（既有类型，采纳链/记忆召回已被
  `au09-adopt-setting-recall` 验收过，零新落位）
- 经 `TurnResultBuilder` 既有 pending/卡/available_actions 组装（AU-09 逐项采纳
  复用），采纳契约零改动

## 1. 开工检查（七问）

- **Contract**：judgment call2 契约新增可选布尔 `author_content_registration`
  （判别规则进 prompt 同源三处）；**I1 不变量规则升级**——候选内容字段的合法
  绑定目标从「Provider 响应字节」扩为「Provider 响应字节 ∨ 作者消息字节」
  （`docs/engineering/scenario-invariants.md` §I1 修订 + `run_i1_causal.exs`
  判定分支 + 新 case；这是规则本体的语义升级并正式登记，不是绕过）。采纳侧
  沿用 06 §4.5 写入治理契约零改动。
- **Invariant**：**作者内容字节纯度**——作者源候选的 body 必须精确等于作者消息
  字节，title 必须是 body 的字符前缀，产品代码与模型都不得改写（I1 新分支机器
  强制）；未采纳前零生产写入（既有采纳边界不变量）。
- **Boundary**：`novel_application`（judgment_protocol 字段、artifact_assembler
  新构造函数、turn_result_builder 薄公开入口、dialogue_planning_service 注入）；
  `novel_domain` 零改动（TentativeArtifactSet 结构原样容纳）；I1 driver 与
  invariants 文档；替身与场景。不动 persistence/web/frontend 生产代码。
- **Consumer**：D8 型真实作者（「把我的大纲存档」五连击的正确终局：候选即刻
  在场→采纳→档案）；Q3b capability_gap 的路径候选从「引导语」升级为「真候选」。
- **Proof**：judgment_protocol 单测（字段归一）；planning service 单测（注册
  信号→pending 候选 body==作者字节）；I1 全量跑（含新 author-source case）；
  I2/I3 不回归。
- **Acceptance Driver**：新场景 `q3c-author-content-materialization`（真实 Tauri：
  发「把这份大纲存档为作品设定：…」→ 待采纳 world_setting 候选可见且 body 含
  作者原文 → 采纳 → 档案/记忆面可见；采纳前零写入）；`q3b-capability-gap-honest-reply`
  同步演进（存档输入现在产真候选——断言从「无 pending」改为「pending 在场且仍
  无 execute/tool」，场景语义随契约升级，D7 先例）。产品零验收感知。
- **Exploration**：world_setting 采纳后进记忆/档案既有探索面（au09 已验收），
  无新增要素物化通道。

## 2. 任务清单

| # | 任务 | Status |
|---|---|---|
| T1 | judgment call2 契约：author_content_registration 字段（schema/judgment map/判别 prompt 三处同源） | 实现中 |
| T2 | ArtifactAssembler.assemble_author_content/2（机械构造，字节纯度） | 实现中 |
| T3 | TurnResultBuilder.attach_author_artifact/2（pending+卡+available_actions 复用 AU-09 组装） | 实现中 |
| T4 | dialogue_planning_service finalize 注入（注册信号→附作者候选） | 实现中 |
| T5 | I1 规则升级：docs §I1 修订 + run_i1_causal 判定分支 + author-source case | done（I1 4/4 pass 含新 case；Stub 同批教注册判定） |
| T6 | 替身教注册信号 + q3c 新场景（yml/driver/verifier/注册面）+ q3b 场景演进 | done（q3c PASS：字节断言+物化事件+作者采纳；q3b/au02 兼容回归 PASS——q3b 断言词与 pending 卡文案不冲突，零改动兼容） |
| T7 | 门禁 + 场景 Tauri PASS + I1/I2/I3 全绿 | done（compile -W/全测/xref/arch/I3/I1/I2 绿；前端 typecheck/lint/vitest 绿；扫描 0 touched；三场景 PASS） |

## 3. 决策日志

- 2026-08-31 — **不代作者切分内容**：作者消息=指令+内容混合时，任何「智能提取
  内容段」都让字节经手（模型切分=模型经手；规则切分=产品经手）。body 取全文，
  杂质修剪走既有 edit-then-accept（编辑权本就是作者主权的一部分）。字节纯度
  与作者体验的张力由既有产品能力消化，不发明新机制。
- 2026-08-31 — **I1 修订是升级不是豁免**：R1 的本质是给候选加第二合法来源，
  I1 的捕获目标（产品代码伪造/修补内容）不变——作者源分支同样是精确字节判定
  （body==作者消息），伪造空间没有扩大。按 AGENTS 红线走正式登记而非 Exceptions
  绕行。

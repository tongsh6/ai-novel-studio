# B84：全项目测试环境作用域、fixture 体系与剩余架构/测试债务

- 状态：**deferred（2026-11-14 作者决定退出当前任务队列，B87 提为当前任务；A0完成；A1/A2已有实施，A2随R01 WIP与b71-pending债务保留；A3/A4及A5 macOS已有验收记录；REV-01 第三轮整改已覆盖 §13.3–13.5，scope 74/74，待独立复核；REV-02 仍开放；REV-03/06 源码修复进展保留；REV-05 独立16/16但首次ready断言前blocker未登记兜底，继续开放；REV-04 精确回归和旧逻辑对照独立通过，已关闭；B84未签收；Windows/Linux不在本次验收范围；恢复条件：作者重新排期或 B87 对应批次后由作者决定）**
- 独立审查报告：[B84 实现审查（2026-11-14）](../../reports/2026-11-14-b84-implementation-review.md)；最新独立复核见[报告 §16](../../reports/2026-11-14-b84-implementation-review.md#16-rev-05-与-rev-04-整改独立复核)；[§15 REV-01 第三轮整改](../../reports/2026-11-14-b84-implementation-review.md#15-rev-01-复核缺口整改结果2026-11-14)待独立复核；§14/§13及更早章节保留历史；执行状态见下方“独立实现审查与整改承接”。
- 来源：
  - [00f 能力图谱 P2-E](../../docs/design/00f-capability-atlas.md)：`novel_web` 193 tests / 532s 慢测试仍待收敛；`novel_common` 日志 I/O 部分已由 ADR-0034（`novel_telemetry`）闭环，本任务只承接 web 慢测试与剩余债务。
  - B71 审核轮架构 P2-10 记录与 2026-11-08 候选。
- 范围：
  1. 诊断 `novel_web` 慢测试根因（真实等待/时序重试/DB 初始化/外部依赖等分类，只读 profiling，先不改测试语义）；
  2. 在**不缩小覆盖**的前提下收敛耗时（如共享测试前置、减少真实等待、泄漏/超时治理；复用既有测试体系与 `scripts/lib/test_env.sh` 统一前置，不手写旁路脚本）；
  3. 剩余架构/测试债务核对（00f P2-E 剩余项逐条处置或登记承接）。
  4. 按作者2026-11-13新指令，整体审查全项目测试入口、fixture、初始化、隔离与退出；在既有框架和 owner 上设计统一环境作用域，从源头消除无必要的重复创建，不仅修R01。设计真源为 [quality-gates §2.5](../../docs/engineering/quality-gates.md)。
- 非目标：不为提速删断言/跳过测试/放宽验收；不引入新测试框架；不动产品行为。
- 验收：全量 `mix test` 覆盖不降、耗时基线前后对比、稳定性证据；每项债务有处置或明确承接；门禁（compile/credo/format/xref/arch/扫描）保持绿。
- 依赖：无外部窗口；可与 B81 设计/实现期并行，但改动只在测试/前置层，不触碰 B81 写域（若需共享文件须协调）。
- 恢复入口：本任务；证据在 `artifacts/` 与测试报告。

## 2026-12-15 常驻开发库回滚复用

作者同意按[数据库复用裁决](../../docs/engineering/quality-gates.md)收敛准入。0d8f727b 已移除作品及会话全表清空。0f680dbd 将仓库根目录的普通 mix test 和普通桌面启动对齐到同一 dev 路径，保持各自的进程与事务边界。桌面仍走 scripts/dev.sh，按独立合成作品、会话、run 定位，跨进程提交不享有 ExUnit 的回滚。不能把预发或其他作品作为测试资源。

Mac 主工作树未设置 NOVEL_DB_PATH，开发库 49 项迁移与主线相符。定向采纳与大纲 22 项通过，八 app 全量 600 项通过。运行前、全量后及关闭连接后主库 SHA-256 均为 b28581378a1b0e59ef7892ad70534c6634faeb3c3178bfb9bae8eb43df7b921f。运行后 WAL 为零字节，连接正常关闭后没有 dev 附属文件。手动 Sandbox 未取连接的查询失败。普通 test 环境 run 未提供资源、空路径、缺失路径、显式 dev 和 stage 均未通过临时库准入。桌面启动脚本语法和 dev Repo 既有文件模式已核对，未启动桌面写入。严格编译、格式、编译环、架构和差异检查通过。

采纳事务一项、大纲两项在 dev 内验证保存点撤销和后续真实业务回读。独立物理提交仍由同一批用例在明确授权临时库上验证。本轮未建库，未重跑独立提交、迁移或破坏性场景。既有 CI 和 release 的隔离库要求不变。

## 2026-12-10 测试资产必要性治理（作者本次明确授权；独立于旧 B84 批次）

以推送后的 B93 结案 47a4ead9 为基线，和 Wave 5 收敛提交 ac17dc74 对比。仅统计已跟踪 Elixir test/support（含原 novel_test App）与前端 src 下测试 TS/TSX/CSS 的物理行数；产品统计为 apps/*/lib Elixir 与前端非测试 src TS/TSX/CSS，排除迁移、Rust、历史报告和生成产物。测试总规模 15059→24997（+9938，+66.0%），产品 32375→40505（+8130，+25.1%）；后端测试13110→21706，前端1949→3291。静态声明数量403+80→518+111，非运行测试数（当前实际524+111，部分后端动态声明）。B93 协调实现 afee6abb 相对原远端47fbc490约新增4882测试行，约占这轮测试净增长49%；不能据此判定冗余。无新增持久扫描器或行数阈值。

增长热点（增量/当前行数）：Application authoring_agent_test +1493/1711、session_history_test +1033/1033、outline_integration_test +995/995、structure_tool_test +632/632、work_archive_directory_test +466/466；Persistence adoption_repository_test +530/635；Web workspace_channel_test +415/554。核真实用例：运行中提问/等待/取消/steer、材料分页/资格撤销、实际候选和结构事务、迁移资产保全均有独立风险，不能按长度或跨层出现就判重复。SessionHistoryTest 内兼有档案分页、搜索观察、摘要和历史材料等职责；增长文件中长场景反复构建 canonical 请求、候选及状态，但部分 setup 是不同责任所需真实输入。后续先按独立行为核重复断言与实际构造，局部复用已有薄 helper，避免拆文件或再造测试框架造成假收敛。现阶段尚未完成逐项删除判定或全部重构。

第一批已实际退役独立 novel_test App：仓内仅 novel_agent 七个 Provider 测试文件使用 TestRequestIR，TestProviderPrompt 294行仅两个 author_text 调用点；原请求夹具133行仅6个方法有实际消费者。将实际6个构造/选择方法归既有 novel_agent/test/support（54行），其余未使用构造、历史文本桥解析、独立 App 及依赖/专属边界退役；使用生产 Projection.text_of 和独立作者消息原文断言，保留跨 App Stub 白名单与生产 lib 禁止测试支撑边界。Gateway 的 Stub 回声单独用例并入真实 Gateway 审计用例（保留原请求回传和脱敏判据）。无产品运行实现改动，无新增 DB/工作树。候选后端测试源码21706→21299（-407行，含 test-only app mix 配置），前端不变；全仓测试24997→24590。实际 Agent 全量148/148（原149，删除一条重复用例），运行命令 cd apps/novel_agent && MIX_ENV=test mix test --seed 0 --no-color，退出0。首次编译/架构检查均通过，但退役目录遗留空 test 子目录产生 Mix warning，已核仅空目录并 rmdir。后续记录最终干净候选门禁。完整后端事务测试仍须明确批准新的一份临时合成库，不能用历史524/524冒充当前结果；不因此重跑已证的实模、桌面或迁移专项。

下一批次优先 Application 的实际业务判据及 fixture 维护成本：先核 authoring_agent/session_history/outline_integration 三文件与 Persistence/Channel 的责任交集；能删除的重复回归与失效路径直接退役，能合并的相同职责在已有测试内保留独立正反例；保留方必须举证其独立业务价值及实际可达风险；不能说明必要性的资产默认退役，而非因无法证明绝对无用就保留。真实作者数据、事务、并发、材料资格和安全保护只保留最小有效直接判据，不削弱产品义务。与现役 quality-gates §2.3 同一规则，不建立新的测试治理 App、测试的测试、矩阵/登记表或数量 KPI。此条仅承接当前测试资产必要性问题，不恢复旧 B84 浏览器/质量运行体系及历史 gate；不改变 B91 当前主线，不冒称全仓治理结案。

### 第二批：作者明确保持激进式治理（2026-12-10）

不以保全既有覆盖量为目标；沿12月6日最高约束，从外到内、从大到小，保留方举证，没有独立现役义务的整组退役。禁止以拆文件、微型重构、另造 helper/模拟器替代必要性裁决。当前基线5f69c0c2。实际变化：SessionHistory三套相同Base/Scope/已提交坐标输入共用本文件内薄构造（保留独立事实断言）；outline集成不重复跑非法chapter_seq输入，转至实际工具准入验证；prose非法参数三类输入同一直接测试，通用无进展规则由现SessionHistory真实观察比较及AuthoringAgent运行控制负责，不为每种字段拒绝重复搭建停止链；AuthoringAgent删重复的拒绝后停止运行（保留已有unchanged_read真实停止/已交付候选保全、纯规则unchanged_rejection证明、参数修正继续的真实运行），不是删除取消、晚到事件或事务义务。整块删除ModelContextWindowSettings.test.tsx（312行、12项手写React hook/节点/事件模拟），其证据不代签真实生命周期；保留实际provider options解码、Rust存储边界及B85原生义务，在原B85记录明确剩余，未新建替代测试或改变产品逻辑。

测试源码净减462行（后端150、前端312）；累计两批净减869行，24997→24128，当前backend21149/frontend2979。实际局部验证：Job wc_job_tvYKI0alT5Qf794D exit0，SessionHistory/ProseMaterialBasis/WorkArchiveDirectory 三文件无库24/24（seed29410）；pnpm check 13文件99/99、类型/格式/Lint及build通过；严格编译、format、xref、arch通过，既有构建体积及Tauri import警告保留。真实DB相关AuthoringAgent/OutlineIntegration修订未执行，不用局部绿代签全量；产品lib和前端非测试源码未改。无新库/工作树/模型调用，开发库SHA256 465bf297d0d167a52a9be8f8a6ba0300eecff7228c372cce473385949adc8496 未变。保持当前治理未结案，后续继续外层历史/测试替身、重复层次与大测试场景的独立义务裁决，最后一次合成库明确授权统一事务门禁；不为每次减法重复创建资源。不恢复旧B84测试体系，不将真实验收缺口冒签。

### 第三批：旧计划聚合协议和固定结构测试退役（2026-12-10）

基线 `77d2113e`，保持作者裁决的激进式减法。实际仓内 `planned_exploration` 已无生产者，现常驻库1647条 canonical 消息只读核对（assistant569/tool453/scope_update314/user148/application_base137/checkpoint25/application_notice1），旧聚合工具观察或应用计划读取 Scope 出现0次；未检查不可访问的其他历史外部库，不承诺旧协议兼容，不改写任何实际数据。按当前 VS-00L/VS-00M 裁决同步退役 Observation 聚合叶/计划读取解析及父子资格分支、Scope 独立计划 Base、RequestIR 旧委托及 Compaction 聚合证据路径；真实原生观察继续按其来源、状态、覆盖、版本及当前资格供应，当前主动 Base 显式绑定及压缩原历史保护不变。旧纯测试矩阵收敛为一条原生 partial 读取/引用表不授信判据，混合压缩测试删计划 Base 分支但保留真实原生撤销、后续正向声明不能恢复、fresh 新读以及三 wire 前缀。Agent 的 LMStudio/Anthropic 固定 name、结构体字段、默认配置值与 callback 存在性检查删除8项；保留实际 Provider 执行、原生 wire、取消、超时、故障和 Gateway 路由等独立业务边界，不移除真实供应商能力。尚未扩大到其它历史 block 类型或全量 Provider 矩阵，避免未经核定的整体删减。

实际差分：后端测试21149→20877（净减272行），前端2979不变，测试合计24128→23856，三批累计24997→23856（减1141行）；后端产品29897→29731（减166行）。Job `wc_job_4Fh9VJ4f_xuO0f9u` exit0：Common 96/96（原100）、Agent 140/140（原148）、Application 无库24/24（seed784410），严格编译/格式/xref/arch 通过，当前生产/测试已无旧协议引用。此为实际 WIP 验证，正式候选提交后记录同源工程核对；完整数据库集成及受影响真实桌面/模型行为仍缺本批验证，不代签 B91、B93 或全仓治理。现库 SHA256 `465bf297d0d167a52a9be8f8a6ba0300eecff7228c372cce473385949adc8496` 未变，quick_check=ok，原工作树唯一，无新库或模型调用（原日志144条），4657/5768无监听。未推送本轮治理，统一 DB 回归仍须另获明确单份合成库授权。

### 第四批：无规模基线的必要性裁决（2026-12-10）

作者本次明确要求「采取激进策略，不设基线」。本轮以现行愿景、设计、真实消费者和独立业务风险裁决，保留方举证；不设测试规模、覆盖率、数量、删除比例或增长限制，不要求历史覆盖量不降。前述统计仅为当时观察，Git SHA仅用于源码身份及实测追溯；旧B84覆盖不降、性能规模对照与历史门禁不作为本轮收口条件。同步收敛AGENTS和quality-gates的逐模块配套测试要求，继续保护有效核心判据、作者数据、事务、并发、权限和真实桌面义务。

全仓跟踪文件引用核对确认Gateway.registered_providers/0只由两项专属测试消费，真实设置入口为provider_options/0。退役无生产消费者方法及两项注册结构测试，将实际可选供应商义务并入已有provider_options测试，未移除供应商能力或执行、取消、路由、密钥脱敏判据。前端合并供应商矩阵与Strata独立解码样例，Splash从固定常量成员断言改由同一实际options解码入口验证；保留真实选择与运行事实，不新增夹具或测试层。

局部执行（Job wc_job_ltsleOZEXoRq-u01，exit 0）：Agent 138项零失败；前端13文件97项零失败；严格编译、改动文件格式检查、xref无环、arch_check、前端全量typecheck及改动文件Lint、git diff --check通过。仅运行无持久化依赖的Agent和前端测试；未创建数据库、未建工作树、未调用真实模型、未运行全量有库测试或桌面验收。后续优先核Application/Common/Agent承重测试的独立义务和当前可达历史协议，删除整组重复或退役机制，不为删减规模而削弱真实风险判据；不改变B91排期。

### 第五批：退役无消费者的 Provider 依赖对象和 final-only 执行分支（2026-12-10）

依据当前愿景与 VS-00L/UA-01 的统一执行职责，从全仓已跟踪生产源码、配置、脚本与测试核对调用：创作主链实际直接由 AuthoringAgent 调 Execution.execute/2（canonical source + opts），保留请求准备、真实路由、准入/执行回执、取消及实际采用请求与已提交消息。旧 Execution dependency/complete/result_fn 及多组 with_* 包装、合成 ProviderRun/Event/Output 的 result-only 注入分支，无当前生产消费者；Gateway.complete 同样无现役调用者。整套退役，而非拆文件或增加替代抽象。Result 只留实际 adapter 输出，不重复挂载执行身份与事件；这些事实继续由同一完整 execution result 承担。历史 UA-01 迁移交付与真实验收原件保留，现役契约前向收敛，不保留旧调用接口。

测试删除旧依赖构造、结果投影、配置包装及重复 smoke；已有真实执行测试合并独立事件顺序、调用/运行/输出同源、拒绝不 dispatch、实际流可见性、取消、DeepSeek 配置/路由、日志脱敏等判据。取消直接调用 CancellationToken，不通过测试专属 wrapper；Gateway 测试改用实际 execute 入口。未新建测试框架、fixture 或平行职责。此批只处理 Provider 旧包装路径，未宣称 Common/Application 等其他测试资产已治理完。

实测 Job wc_job_tLxzrTop3jALUHKs exit 0：生产及测试环境严格编译、xref 无环、arch_check 通过，Agent 全量 132/132，改动文件格式及 git diff --check 通过。生产与测试源码差分仅用于事实观察，不设规模目标。不启动持久化、不建库、不建工作树、不调用真实模型；完整数据库集成与真实桌面仍未在本批重验。

### 第六批：RequestIR 历史写入与重复请求准备入口退役（2026-12-10）

按当前 SessionHistory.build_request_ir → prepare_execution → RequestIR.select_supply → Gateway 的真实消费链，退役无生产消费者的 prepare_request/2 与 Tools.select/2 二次工具筛选、append_validation_result 历史写入、validate_used_refs 与 pending_call_ids 测试查询及无调用的 append_committed_messages、ir_version、rejection_message。保留现役 select_supply 的交换闭合、实际材料资格、历史 refs/身份/消息校验、三 wire 投影。真实历史拒收与工具结果不能因废弃写入 API 丢失：已存在开发库 immutable read-only 查询 1647 条会话消息，含 2 个 validation_result 块与 14 个含 raw_arguments 的工具块，无 WAL/SHM；仅统计，不改写内容。未推断其他未知库的事实。

删除旧入口专属5个 Common 用例，并移除重复校验断言；有独立价值的历史拒收、待处理交换与工具版本等改由现役 select_supply 和实际 wire 核定；Anthropic adapter 发送前拒收继续实际测试。未新增测试支撑或统计门禁。旧 append_assistant_result 尚保留，发现其与真实 AuthoringAgent 构造链存在参数保真证明缺口，登记到现有 B71，不用旁路测试冒签真实行为，也不改变 B91 排期。

实测 Job wc_job_yhKWadJep9_vtdqf exit 0：Common 91/91、Agent 132/132，生产及测试环境严格编译、xref 无环、arch_check、改动格式、git diff --check 通过；源码变化仅作事实观察，不设规模基线。未创建数据库、worktree 或调用真实模型；完整事务/桌面仍未重验。

### 第七批：真实调用事实唯一化与可验证组件组合（2026-12-10）

作者明确减少行数只是附带效果；组件化、组合优先应减少测试依赖与重复。以真实产品价值、唯一职责、有效业务保障和维护成本裁决；不以测试数量或净减行数评价成果。已在现有 AGENTS、模块边界 §3.2.6、quality-gates 中落实：真实组件可直接调用和必要组合验证，不造测试专用包装或逐组件测试指标；跨事务、生命周期、真实传输和桌面体验仍核独立义务。

实际 adapter 已保留原始参数，旧 AuthoringAgent 却将无效参数转为空对象并自行构造调用块。改用现役 ToolCalls.blocks/3 一次构造，真实执行、观察、持久化与回查共享；完整历史保证唯一调用身份，实际工具定义决定版本。原始参数、原生 ID、执行身份与历史读取不丢失，非法参数直接拒绝，不进入工具业务；旧结果追加路径退役。现有测试改用真实组件，不新增框架或平行路径，原独有业务义务承接 B71，不改变 B91 排期。

实测：Common 91/91、Agent 132/132（Job wc_job_MPK06mSKSBOmmCdC），Application SessionHistory 12/12；生产与测试环境严格编译、xref、arch_check 通过。直接调用真实组件验证 nil 拒绝，并组合实际 native_tool_call、ToolCalls.blocks、AgentTools.execute、RequestIR.select_supply 与 Chat 投影验证错误参数原字节、拒收回执与调用身份，exit 0、Repo 未启动。AuthoringAgent 集成场景仅编译，未获数据库批准不运行；真实模型及桌面未重验。未创建库或工作树，不以代码规模变化作为交付证明。

### 第八批：旧候选与作者出口消息类型退役（2026-12-10）

实际开工 HEAD `8a5821f8`，沿已完成的第四至第七批变更继续，不以历史规模或用例数量为目标。核现役生产源码、前端、配置及实际常驻库1647条 canonical 消息：`tentative_artifact` 与 `author_exit` 仅剩旧构造/读取/验证/测试分支，无实际生产者及存量消息。候选实际经工具交换与 Interaction 提交，运行终态及等待经实际 Run 和 application Scope 事实提交。依 VS-00L 最新裁决同步退役旧 role/block、构造、校验、历史 hydration、工作材料分类及旧 G4/G5 专属投影用例；空 Base/Scope 不得取得材料资格的独立判据保留。现行候选采纳、权限、等待/取消及三 wire 真实义务不减，不增兼容层或新测试框架。实际 Common 89/89、Application 无库24/24（seed458397），严格编译、格式、xref、arch_check 通过。上述为提交前实际验证，完整事务与真实桌面未在本批重验。

进一步只读核定：现库仍有2个真实 `validation_result` 块，分别为 application_notice 的未接收回复及 tool_result 的历史判断通过回执；不能按无存量旧类型整体退役。保留这两类原作者历史的读取、来源和投影义务，仅继续裁决无实际消费者的构造入口及重复/假想组合，不将读取历史等同于需要完整维护旧写入体系。未检查不可访问的其它外部库，不承诺旧协议兼容。开发库 SHA256 `465bf297d0d167a52a9be8f8a6ba0300eecff7228c372cce473385949adc8496` 未变，quick_check=ok；无新增库或工作树、无真实模型调用。未取得当前治理批次明确单库授权，完整后端集成仍待统一执行。

### 第九批：过时会话退出，退役旧拒收兼容层（2026-12-10）

第八批干净候选 a41ea30e，Job wc_job_TJAIRgk1wEghxhKZ exit0：Common89/89、Agent132/132、Application24/24、编译/格式/xref/架构通过。作者随后明确「会话记录不符合最新版本逻辑的可以移除，而不是兼容代码」。按该裁决同步现役 AGENTS、VS-00L/VS-00M、B94，不扩大为删除真实作者资产的授权。

实际数据清理：固定 dev 中唯一含旧 validation_result 的会话 b343082e-4cd4-4295-a2d8-d5a4a58d168c，work a13bf30c-6c13-438e-acf6-8cc1b0d3a19f（B94 验收：天龙长章），状态 EXITED，两条旧回执 author_visible_narrative_invalid/judgment_validated；无 pending/resolved 候选、无子会话、无跨 owner 存量引用、无连接持有者。原始 B94 文件日志/AX/截图存在，保持不变。首次只读扫描遇二进制UUID解码失败，未写入；按 surrogateescape 修正。仅打开现有库 mode=rw、BEGIN IMMEDIATE、foreign_keys=ON，按精确会话/Run/Provider身份删除 provider_events4485、provider_outputs18、provider_runs18、agent_events115、agent_run_steps22、agent_runs8、decision_traces7、author_action_receipts1、authoring_session_messages82、authoring_run_segments8、interactions16、work_sessions1。提交前38张表所有保留行数量及排序逐行哈希一致，quick_check=ok/FK空，实际 commit。首次关闭后辅助文件断言失败但事务已提交，未重试删除；独立复核旧会话0/旧block0、canonical1565，WAL0字节且无holder，现库checkpoint truncate=(0,0,0)后回收辅助文件。最终库7作品/17会话/45章对象/44章槽/44稿，SHA256 3f6c9530d164ab50ab6796375bb36be1fee4e93d2d93a1d4529b83eb87227cfe。未创建库/备份/工作树、未调用模型；B94原结案和历史证据不改变，原会话不能再复跑。

产品契约：移除旧 validation_result、R08 无工具拒收绑定、历史 hydration、旧 wire 投影及15项独占测试整文件，移除无生产者的 judgment_decision action-only 矩阵。真实工具回执统一 observation，application_notice 仅选窗派生文本，不作为合法 canonical 来源；原生调用身份、原参数保真、真实错误、材料资格与压缩覆盖保护保留。首次 Common 因 eligible? 遗漏 Scope 三参分支10项失败，修复接口一致性，不删失败用例，Common73/73。Agent 首次日志脱敏回归发现旧测试写 novel_telemetry 却恢复 novel_common 且进程内目录命名可碰撞；修复真实环境归还、独占随机目录，保留日志脱敏断言，未盲删未知历史临时目录。Job wc_job_Gokh0FmI_9XE3y4p exit0：Agent132/132、Application24/24（seed789541）；编译/格式/xref/arch 与 Common73/73已通过。完整后端事务及真实桌面仍未重验，不将局部绿代签，不擅自建库。

### 第十批：旧阶段准备、空材料声明与无消费者摘要入口退役（2026-12-10）

以干净 07ee4db2 实际源码起步。生产全仓唯一 Operation 消费者为 ChapterSummaryMaintenance.summary_request -> text_operation；旧 Operation.prepare、continue_run_envelope、add_tools、append_scope_update/next_scope_revision 及 Scope 对应写入 helper 无真实生产消费者，整组退役。used_refs 在所有实际生产请求恒空，现库段头无该字段，退役旧校验及仅为它存在的测试；保留真实 Base 绑定、Observation 与候选材料资格、当前请求引用审计。测试通过真实 RequestIR.message/scope_block/Observation 及当前 Compaction.validate，不借退役构造。讨论摘要物化的 material、来源编码/验证、重复 range helper 和仅为测试暴露的代理接口无实际生产消费者，删除生成入口及专属测试；保留现行有效 v3 读取及原文片段、覆盖保护的直接判据，不新增兼容层。

首次严格编译因私有函数遗留 @doc 警告失败，改为注释；实际 Job wc_job_JNlLfZzVAC0rxq9D exit0：Common70/70、Agent132/132、Telemetry38/38、Application24/24（seed210228），严格编译、格式、xref、arch通过。数据库无新建、无模型调用/工作树、现库SHA256 3f6c9530d164ab50ab6796375bb36be1fee4e93d2d93a1d4529b83eb87227cfe 未变。

实库只读核查：21个 checkpoint 中20个原生只读交换，唯一带 discussion 记录位于已退出合成会话 d8786842-5248-4dd9-81c7-d4dbba57f2f2（B94 C8），10条消息、3个运行段、3个 provider run、0交互/子会话。实际 SessionHistory.history_page 以只读查询取得的真实存储行完整回查：原记录逐值一致，covered_sources=1；但 v3 response_sha256 2e13a905a219988300161d7f6af9ac6273e1da60c1d4591108cb5fa9a452aa03 与实际字节哈希 23b912d2cd8409f386a1ab41ef0a953c0ebff9dfead4b2c47430c85743ca521b 不符，全部10条 run_status=nil。首次复核断言失败，后诊断分别定位实际条件，不能以版本名或原报告冒称当前有效重放。仅只读原文成功，不签真实当前投影/继续执行；按作者裁决另核旧会话及专属 reader 退役，不为旧数据加兼容或补造状态。原始证据不改。完整事务及实际桌面仍未在当前治理候选重验。

### 第十一批：C8 过时合成会话及旧讨论摘要完整退役（2026-12-10）

以干净 2bf5e988 开工。先纠正第十批的 hash 判断：首次清理事务在断言阶段发现真实 DB 原字节 hash 与存储 2e13a905a219988300161d7f6af9ac6273e1da60c1d4591108cb5fa9a452aa03 一致，未提交删除；此前跨进程读入后的 23b912... 不可作为损坏证据。回滚辅助文件检查并回收。实际现有 Repo 单连接 query_only=1、无应用启动，经生产 SessionHistory.load_messages 读取 C8 十条真实消息，直接核原字节 hash 相符、全部 canonical run_status=nil，Compaction.validate 实际返回 {:error, :checkpoint_protected_or_repeated_message}。旧段头与现役逻辑不符，非原文损坏；不补造状态或维护兼容。

按作者现行裁决、合成归属与独占身份，精确清理已退出的 B94 C8 会话 d8786842-5248-4dd9-81c7-d4dbba57f2f2，原作品 a13bf30c-6c13-438e-acf6-8cc1b0d3a19f 不动。3个已完成 run、3个 provider run，无交互、采纳候选、子会话与跨 owner 现有引用。原 recovery-transaction-first.json/second.json/.exs 三份证据哈希不变。仅打开现有库 mode=rw、BEGIN IMMEDIATE、foreign_keys=ON，删除独占 provider_events21/provider_outputs3/provider_runs3/agent_events7/agent_runs3/authoring_session_messages10/authoring_run_segments3/work_sessions1；38张表其余保留行逐表数量与排序行哈希一致，quick_check=ok、FK空后 commit；WAL checkpoint truncate=(0,0,0)，无 holder，辅助文件回收。现库7作品/16会话/45章对象/44章槽/44稿/1555 canonical，20个 checkpoint 均为原生工具 call_ids，非空 message_refs 与 discussion 各0。SHA256 b9237e32e2930813f8de697ad8dcddef7610a979a82af9c9ad4335bd6527460a。未创建数据库、备份、工作树或调用模型。

无现役摘要生产者/有效存量消费者，删除 DiscussionSummary 整模块、discussion 构造/读取/投影、assistant 摘要覆盖资格、独占工作单元组装及专属测试；保留旧 Scope 的独立精确选择/资格约束、作者及模型回复原文、现役工具完整交换、真实覆盖与原文回查。当前 checkpoint_created 由活跃 owner 内存广播，去除恒零 discussion_messages 计数及前端对应消费、文案/旧场景测试，不迁就退役事件协议；原历史证据不改。实际 Job wc_job_uXVGiQwnKhrtq8U2 exit0：Common61/61、Agent132/132、Telemetry38/38、Application无库24/24（seed396449），前端13文件96/96，类型/格式/Lint/build、严格编译、xref/arch通过，既有构建体积和Tauri导入提示非阻断。测试源码与产品净减689行（修改产品及测试13路径，文档同步另计），不以数量作为目标；相关独立风险判据保留。完整事务与真实桌面仍缺当前治理候选验证，尚未取得本次新库明确授权，不提前签收全仓治理。

### 第十二批：有界收尾与本次专项退出（2026-12-10）

作者确认最后一批只处理已核定冗余；组件化、组合优先和生产代码可验证性的进一步改善随真实业务任务完成，不再独立扩大本次治理。以实际干净 HEAD f39da3c9 开工，核全仓跟踪生产代码、配置、脚本与现役设计：ContextPressure.admit_prepared 和 window 仅有测试消费者，前者重复现役 SessionHistory.preflight/use_current 与 prepared 政策消费，后者重复 window_info。退役两包装及专属断言，保留实际 prepared 的已知超界、未知、身份不符、维护线与配置来源判据；Provider RequestCapacity.check 仍承担物理发送前独立容量约束。测试恢复原 context_window_overrides，不删除未由该测试拥有的环境项。Foundation 通用 Enums.Status 无现役消费者，退役定义及断言，实际 AdoptionStatus/StructureStatus 等持久状态合同保留。OpenAI-compatible 供应商身份常量断言已由实际 Gateway 可选供应商契约承担，不再重复；真实供应商默认/地区 endpoint 是实际传输配置，保留直接 from_config([]) 验证，避免依赖外部运行时覆盖值。现役文档同步；未触及 B91 范围、未新增抽象或测试框架。

统一实测（Job wc_job_3CBDpzXZqGv4Q5pF exit0）：Foundation 14/14、Domain 25/25、Common 61/61、Agent 132/132、Telemetry 38/38、Application 无库 26/26（context_pressure、presenter、session_history，seed0，Repo 未启动）。前端实际 vitest 13文件96/96、tsc -b --noEmit exit0；生产及测试环境严格编译、改动格式、xref 无环、arch_check、git diff --check 通过。退役接口和 Status 已无现役源码引用。现库 SHA256 b9237e32e2930813f8de697ad8dcddef7610a979a82af9c9ad4335bd6527460a 不变、无 WAL/SHM；未建库、工作树、调用真实模型，未变更作者数据。

**专项收口裁决**：本次已知失效/套娃测试、退役协议和测试专属机制的专项减法结束，主要有效业务与独立风险判据保留；不是宣称所有测试无冗余或全仓业务验收完成。保留的 Agent 生命周期、材料资格、作者内容、采纳原子性、并发、持久回放、前端真实交互等测试随其生产职责推进和优化，不因行数、测试数量或夹具体量再次开设全局治理。完整有库 Application/Persistence/Web 集成、Rust 原生检查及真实桌面/模型验收未在本候选重验；需要新库的验证须另获明确授权，相关独立业务义务由现有任务承担，不用纯测试冒签，不以本轮专项结束取消这些义务。恢复 NEXT 中 B91 主线；不新建治理任务或变更队列，不设规模基线。

### 第十三批：前端与原生桌面测试治理补漏（2026-12-10）

作者指出前次专项前端覆盖不足，纠正第十二批全局收口的判断。实际干净 HEAD 0fdf3414。核当前 React/TypeScript 生产消费者、全部现有测试文件主题和 Tauri/Rust 原生测试。此前 77d2113e、bbba4786、f39da3c9 仅移除模拟设置组件测试、合并供应商矩阵及旧 discussion 展示，不等于独立前端治理。此次退役无消费者的 modelProvider 保存/显示/URL 校验包装及旧模拟写入，保留实际桌面安全持久化 owner 与 WorkbenchScreen 启动恢复读取；旧测试不能证明当前 ProviderSettingsDialog 的保存按钮执行过本地写入。按 SU-01 当前产品契约登记保存—重启恢复接线缺口，改现有 API 测试验证真实 loadAndSyncModelProviderState 已存配置恢复，并保留后端 URL 验证。退役 providerHealthName、authorVisible 无消费者品牌/枚举包装、socket.onTaskState（真实 export 订阅仍在）；整理提示相同收起状态和来源渲染的重复用例归并，不牺牲实际显示与可达性判据。Rust 删除 TempDir 测试夹具自测，RAII 资源清理本身仍用于真实文件/进程测试。未改现役 UI 渲染或用户操作链路。

其他静态发现：助手昵称与 sidecar 启动状态模块虽无现役 UI 消费，但 SU-03/SU04 仍有有效作者体验义务，登记原责任文档而非机械删除产品能力；pendingUserMessages 冷启动读取无 UI 消费，B91 已明确不冒称自动重放/冷启动恢复，不借本次扩大任务，保留实际 outbox 文件安全与现有提交回执义务。组件化与业务行为改善随原任务，旧截图/旧验收不代签当前版本。

实测 Job wc_job_Nbc_J-t1RYL6H1A2 exit0：前端13文件92/92、tsc -b --noEmit、受影响文件 eslint、Prettier、Vite build 通过（既有分包体积/动态导入提示）；cargo test --locked --offline --lib 24/24 通过（真实原生文件、并发、权限、进程/端口检查，不启动应用或数据库）。现库 SHA256 b9237e32e2930813f8de697ad8dcddef7610a979a82af9c9ad4335bd6527460a 不变且无 WAL/SHM，未建库/工作树、未调用模型。现役 UI 布局和操作未修改，未执行真实 Tauri 页面/完整事务验收。专项仅完成本次独立前端必要性核查及已确认冗余的清理，非宣称所有 UI 义务通过；B91 主线安排不改，不以规模作为退出判据。

### 第十四批：前端真实入口与跨桌面启动依赖收敛（2026-12-10）

实际干净 HEAD 3576bbf3。静态追踪 main.tsx 的本地导入图（含 type-only 与显式动态 import），全部13个现役测试文件的直接被测模块均与生产入口相连；仅 assistantDisplayName.ts、desktopSidecar.ts 两个孤立运行模块已登记 SU-03/SU04 的真实产品接线/取舍义务，不将缺消费者自动等同废弃业务。核剩余测试目的，主要为真实消息归属、采纳、作者问答、订阅、分页、连接刷新、UI 原语及桌面文件/进程风险，不按规模强拆。

本批处理实际冗余：WorkbenchScreen 启动只消费恢复配置的副作用，旧 loadAndSyncModelProviderState 返回 options/stored/secretStorage 没有生产消费，固定 Rust capability 命令也不提供实际可用性证据，额外读取失败还会阻塞恢复。改 restoreModelProviderPreferences：无已存选择不访问后端、不伪造切换；有选择时读取真实偏好与密钥、从当前 options 取缺省并提交一次配置，健康与设置读取仍由现役各自 owner。退役旧状态包装、固定 capability 命令/类型、专属模拟断言，保留 Rust 真实 local-file 文件安全及保存命令，不触碰已存密钥或修复范围外的保存接线；已存 purpose_models 归一化由真实恢复请求与现有 configureProvider 共同验证，不公开测试专用 helper。会话 URL 构造与内部读入口收回模块私有，已有测试从直接比较拼接字符串改为真实 resolveActiveSession、searchSessionHits、sessionFactsQuery 的 HTTP 边界（含历史定位、实际游标和返回事实）。TurnResultWire 私有化诊断 helper，现有测试验证真实 parseIncomingTurnResult 原样透传、实际错误告警及同轮去重，不替代当前 UI 或后端契约验证。未改变页面布局、作者操作或新建测试框架。

首次验证前端89/89、类型通过，随后全量 ESLint 因新测试 matcher 的 any 赋值失败；修改明确的诊断类型和真实断言后同一范围复验 exit0：前端13文件89/89、tsc -b --noEmit、全量 ESLint、改动 Prettier、Vite build、cargo test --locked --offline --lib 23/23 通过；既有 Vite 分包体积与动态导入提示仍在。当前开发库 SHA256 b9237e32e2930813f8de697ad8dcddef7610a979a82af9c9ad4335bd6527460a 不变且无 WAL/SHM，未建库/工作树/调用真实模型。未重验完整数据库事务、真实 Tauri 页面或 provider 保存—重启链路；保留 SU-01/SU-03/SU04/B91 各自有效义务。剩余主要测试已有实际消费者和独立判据，后续组件化按真实业务任务推进，不再为规模或消除所有内部 helper 扩张专项，不设基线；B91 队列保持。

**2026-12-10 任务池转交（作者确认）**：第十三、十四批发现的独立产品问题已有唯一执行落点：[SU01 保存与恢复](SU01-file-level-closure.md#现役模型配置保存与恢复)、[SU03 昵称必要性](SU03-file-level-closure.md#助手昵称的现役产品必要性)、[SU04 启动反馈](SU04-desktop-sidecar-packaging.md#现役启动失败反馈)。已按现有 NEXT 与全任务池索引补位，分别明确 B85/B88 协作边界；原 B91 当前选择保留。后续状态和关闭证据只回对应责任卡，不在 B84 新建实施批次或镜像状态；转交不等于修复。

## 文本匹配与现役消费者复核

2026-12-13 [P1 全面检查](VS00D-G-GAP-RECONCILIATION.md#从作者要做的决定复核采纳流程)，基线 `539080f5`。下列发现随相应组件和验证资产治理核销，不改变先前批次结论。

- `AuthorVisible.Text.validate_narrative` 按禁用词表和模式检查整段文字。无库传入“他的暗号是 chapter:secret。”会返回 `:author_visible_narrative_invalid`。现役生产代码未找到该函数或 `NovelFoundation.parse_ordinal` 的调用，未证小说被过滤。`transcriptCompactionView` 的两条正则只处理来源名称，当前 `AuthoringAgent` 提供固定名称“已查阅的创作资料”。清理前核公共导出和事件来源，退役无消费者的专用规则与陈旧说明，保留现役名称映射及真实的来源保护。
- `authoring_agent_test.exs` 和 `gateway_test.exs` 分别在序列化后的整组消息或请求体中找“不用打斗，改用对话”“原始较长窗口”来决定模拟回复或计数。历史引用同句也可能命中。前者另有用户消息块断言，不能据此宣判测试无效。随对应资产复核时用旧轮同词、新轮改述作反例，核实际用户块、选中窗口与交付事件。保留验证原文逐字保真的断言。

## 延期部分的资源与证明

原批次证据按原平台保留。当前业务测试只验证实际产品，真实 Tauri、sidecar、数据库各按明确 owner 和本次授权释放；不为旧 driver/fixture 增建自测或历史库。Windows/Linux、打包、外部 CI 及独立工程债仍按原条件分别留缺口。

## 验收资产与规模治理债务登记（2026-11-12 复核）

以下债务由 2026-11-12 B71/B81 复核的 clean/架构审计登记，归属本任务（测试/验收资产层，
不改产品行为）。修复前不得把相关断言的"通过"当作有效验收证据。

1. **browser driver 与当前 UI 契约漂移（driver_stale）**：`frontend/slice-verify/external-ui-driver.mjs`
   仍有多处查询 `section[aria-label="推理"]`（约 8 处：`installReasoningStreamObserver` 及
   `driveAgentSessionTranscriptLazyPage` / `driveUa01AgentBoundedRosterToCharacterDesign` /
   `driveAgentConversationTurn` / `driveAgentProviderExecutionActivityRestored` 等），而前端
   `WorkspaceChat.tsx:930` 已移除该重复 landmark（「推理」现为 `agentRunTimeline.ts` 的可见
   label 文本，区域契约是 `aria-label="本轮创作过程"`）。这些场景在 `quality/acceptance/scenarios.yml`
   仍为 active，若在真实窗口运行会出现假阴性/超时。修复方向：改用用户可见语义
   （`[aria-label="本轮创作过程"]` 或时间线可见 label），改后必须重跑对应 Tauri/nightly 批次并
   保存证据；不得用旧 landmark 继续判绿。
2. **规模治理盲区**：`node scripts/check_module_size.mjs` 只扫 `apps/*/lib`、`apps/*/test`、
   `frontend/src`；`frontend/slice-verify/external-ui-driver.mjs`（41,360 行）与
   `native-tauri-verifier.mjs`（27,318 行）、`scripts/lib/native_ui/`（80 个 mjs）不在 ratchet 内，
   也没有 B78 拆分排期。处置建议：先把验收脚本纳入 module-size 观察名单（门槛可高于生产代码，
   如 1500–2000 行）并登记 baseline，再按「一次一个文件、独立 refactor commit」拆分；在此之前
   至少禁止在未登记情况下继续扩大这两个文件。
3. 已在本轮修复、无需跟进：`scripts/lib/native_ui/README.md` 索引补全 10 个漏列 mjs（含 g3）；
   `apps/novel_e2e/README.md` 补齐（目录可达性规则）。

## 2026-11-13 R00 核实的质量测试前置债务（可独立推进）

来源：[B87 R00 基线](B87-model-interaction-request-projection.md#95-验证状态与恢复)，HEAD `89b44a95` 的 [CI run 43294123379](https://github.com/tongsh6/ai-novel-studio/actions/runs/43294123379)。本节只登记测试前置层的具体修复范围；本任务仍未实施，不把代码问题笼统视作环境故障。

- `scripts/lib/quality/au15_preregistration_check.test.mjs` 直接调用真实仓库检查器，并读取 gitignored `artifacts/model-contracts/b39-cp1/au15-preregistration.json`；干净 CI 缺文件即失败。应让现有检查器消费显式输入/输出，测试使用隔离且自足的夹具；保留缺文件、缺前置、冻结状态等失败语义，不提交真实运行产物充当测试依赖。
- `scripts/lib/quality/evidence_chain.test.mjs:411` 在仓库 `tmp/` 未存在时调用 `mkdtempSync`，导致 ENOENT。复用该文件已有 `os.tmpdir()` 模式与测试清理；验证原本的拒绝覆盖/显式覆盖行为，不删断言。
- `scripts/lib/quality/manifest.test.mjs` 两项真实仓库断言硬编码 231/233，与实际 232/234 漂移。应按 registry/扫描来源分别校验集合、草案分离、重复/漏项和路径边界，另用小型固定夹具测精确数量；不能仅把常数加一或删除仓库完整性断言。
- 验收：上述完整质量 parser suite 在无用户 artifacts、无预建 repo/tmp 的干净 checkout 中通过；既有正反例仍有效；入口无模型/产品写入；`quality_manifest` 检查、NEXT/索引及适用 ub-mode 门禁通过。使用现有框架，不另建测试库。

本地 `mix test` 同 HEAD 为 3185 tests/0 failures，其中 web 196 tests/548.1 秒；旧 193/532s 是历史基线。远端 Dialyzer 与 Windows smoke 失败另见 B87 归因，不能由本节测试修复代签生产类型修复或 Windows 实测。

## 2026-11-13 B87 复核发现的既有 G2 判据复杂度（未整改）

现役 `scripts/lib/native_ui/authoring_g2_evidence.mjs` 的既有页面/候选验证职责过于集中。B87 R01 使用新鲜 Node LCOV 和真实 crapper 复核时，未修改函数体的 `pageCheck`（CC46）、`normalizeOrder`（CC13）、`g2CandidateEvidence`（CC22）、`visiblePageSurface`（CC22）等仍超 CRAP10；`git diff --unified=0` 证明本次修改只在原状态解析段及新增 AX 读侧，不能把整个文件说成已达标。完整证据为 `artifacts/model-contracts/b87-r01/20261113/method-v2/leader-crap-current.log` 与同名 JSON。

- 本任务继续承接这些**原有**验证职责的收敛：按输入边界/事实关联/页面观察分开，先核真实消费者和既有职责，不另建一套验收状态机；保留全部原正反例与真实页面场景。
- B87 R01 **新增/修改**的 `statusTokenKind`、`axTurnOutcome`、`capabilityGapFacts` 等超限不转嫁本任务，必须在 R01 内解决。
- 验收仍须真实覆盖与有意义的变异反例，不能通过移走文件、排除方法、降低阈值或抽出无消费者壳层掩盖复杂度；本登记不代表整改完成，也不代表认可既有判据正确。

## 2026-11-13 全项目测试体系审查与统一方案

### 授权与审查边界

作者要求先整体审查、查明已有入口与fixture机制，再设计统一作用域、初始化、隔离和退出；禁止另建平行测试框架。本阶段只读源码/现有记录并修改本任务与既有工程规范，不改测试实现、不清理既有残留、不运行测试/编译/变异/模型/页面。原NEXT执行保持暂停；本次审查不代表恢复B87的旧验证循环。

基线HEAD `e0976d98`，包括当前未提交R01实现。全仓非忽略源码清单在 `artifacts/b84-test-system-audit/20261113/source-inventory.json`：10个umbrella app，334个Elixir测试文件、81个scripts测试文件、53个前端源码测试文件、2个外部driver自测文件、1个含内嵌测试的Rust源文件、2个spike测试/支撑文件，共473个文件，**不是用例数量**。文件名、`node:test`导入及资源关键字用于导航，不用“文件内没出现cleanup”直接判泄漏。

3个dsh-worker事实采集任务均以`turn/end: error`结束（backend已进行19步，其余未进入采集），没有可验收交付；错误未暴露更具体原因，不归因于余额/网络/磁盘猜测。leader据当前源码完成以下入口及代表性生命周期穿透审查。现有运行记录只作为历史事实，本轮不把静态检查称为运行验收。

### 已有入口与机制清单

| 面 | 已有入口/fixture | 已核实作用域与退出 | 审查结论 |
|---|---|---|---|
| 后端工程门 | 根`mix.exs:check`，`apps/novel_persistence/mix.exs`的test alias | alias执行create/migrate；`config/test.exs`缺省按PID+partition选SQLite，显式`NOVEL_TEST_DB_DIR`供多命令共用 | 已有进程/分区隔离，不是每个后端case重建整库；尚缺跨入口统一的拥有/借用及文件退出契约 |
| Ecto用例 | `apps/novel_persistence/test/support/data_case.ex` | `Sandbox.start_owner!` + `on_exit(stop_owner)`，每case事务隔离 | 直接复用；不替换为手写清表或全局共享可变DB，不恢复全仓max_cases=1 |
| E2E app与实际场景 | `apps/novel_e2e/test/novel_e2e_app_smoke_test.exs`及外部场景入口 | 该app当前测试只证明模块可加载；真实页面场景在外部runner | 不因目录叫e2e就认定已有全链环境或覆盖；不为统一而搬进一套旁路页面 |
| Application/Channel | app/web `test_helper.exs`，`agent_run_cleanup_helper.exs`、`agent_event_relay_helper.exs`，web `ConnCase` | relay跟随调用者退出；Channel模块手工启停Sandbox，先await_quiescent再停owner | 已有进程与DB顺序约束；cleanup遍历整个supervisor且到期返回`:ok`，不能当成本case已全部退出的证明 |
| 共享后端fixture | `apps/novel_test/lib/novel_test.ex`、`TestRequestIR`、`TestProviderPrompt`；agent的`authoring_task_fixtures.ex` | novel_test只依赖common，提供纯契约与请求fixture；运行时替身留agent test/support | 保留纯/运行时边界，不把novel_test改成全局环境管理器 |
| Node脚本测试 | `node --test`，quality CI按`lib/quality/*.test.mjs`执行；另有`*_test.mjs`独立断言入口 | 各测试族自己定义fixture；`scripts/lib/test_env.test.mjs:16`已有创建后`t.after`回收的正确模式 | 复用既有模式，统一作用域，不能以“有公共setup函数”代替生命周期归属 |
| Node质量/原生证据fixture | `lib/quality/manifest.test.mjs:29/64`、`lib/native_ui/fixtures/authoring_confirmation_scenarios.mjs:389`、R01 temp helpers | manifest helper及其caller未注册目录退出；confirmation纯评估测试`:708`创建testDir未回收；另一batch测试`:262`的withBatch已有try/finally，不能混为同类 | 问题超出R01且已有正确模式；case只声明差异，纯规则移出DB构造，重型基准在运行内复用 |
| 共享Shell前置 | `scripts/lib/test_env.sh` | 解析/创建DB目录、create+migrate、HTTP/端口预检；已有caller可复用；无与申请对应的通用release | 是统一方案首要承接owner；明确父/子入口借用、初始化次数、reset边界和退出 |
| Vitest | `frontend/package.json:test` → `frontend/vite.config.ts`，只发现`src/**/*.test.{ts,tsx}` | 配置未声明统一globalSetup/setupFiles；文件内已有beforeEach/afterEach、unstubAllGlobals、store/timer复位 | 保留现有轻量测试；按需共享只读fixture，不引入不需要的浏览器/后端全局环境 |
| 浏览器外部场景 | `slice_verify.sh` → `frontend/slice-verify/external-ui-driver.mjs` | driver主体finally关闭browser，Shell有进程树退出；launch/newPage早于该try，早期失败需外层证明；固定artifact路径开跑时rm -rf | 复用真实入口，补部分初始化失败和退出归属；证据/scratch混用与覆盖迁到既有唯一批次机制 |
| Tauri原生场景 | `tauri_slice_verify.sh`、native batch、`native_ui_wait.mjs` | 原生模式拒绝复用已有artifact目录、独立DB/profile；EXIT/TERM/INT处理与`native_app_ownership.mjs`按独立可执行路径回收 | 直接复用；非原生分支的覆盖/reset与多处cleanup `|| true`需区分证据保留和退出失败，不复制第二套生命周期 |
| 真实Provider探针 | `probe_run.sh`、既有dogfood入口 | 已隔离MIX_BUILD_PATH、限制探针并发、保存原日志；真实模型服务由作者环境提供 | 继承共同run作用域，服务仅借用；不能为退出而停止作者模型或改全局设置 |
| Rust桌面单测 | `frontend/src-tauri/src/lib.rs`的`#[cfg(test)]`，CI `cargo test --locked` | 多处创建temp目录后在断言末尾remove_dir_all；panic可越过该语句 | 需要按Rust原生生命周期/外层owner归还资源，不引入Node作为Rust测试框架 |
| Python离线契约 | `scripts/model_contracts/model_interaction/check_all.py`与`paths.py` | 固定只读fixture、独立时间戳输出、拒绝覆盖已有summary；生成wire用于对照 | 已有输入/输出边界；保持为离线设计证明，不并入真实Provider测试，不把证据输出自动删掉 |
| CI/全量入口 | `.github/workflows/ci.yml`、`nightly.yml`、`ai_static_scan.sh`、`task_done.sh`、`quality_accept.sh` | CI给invariants/mix test分别指定DB目录；PR fast set与nightly全量分开；静态扫描先调用test_env前置 | 已有分层，不重建CI体系；本地/CI/嵌套入口统一作用域与退出，完整门禁保留 |
| Git提交入口 | 本机`core.hooksPath=/Users/loong/scripts/git-hooks`的pre-commit委托lefthook | 当前仓库未发现lefthook配置；本次文档提交实际提示未找到配置，退出0 | commit成功不代表质量门自动执行；A5须明确本地提交与既有gate的接线，不改全局hook、不复制第二门禁清单 |
| 技术spike | `spikes/v2_verification/mix.exs`与test_helper | 独立Mix项目和验证入口，不参与产品umbrella | 保留独立验证性质，资源仍受同一所有权原则约束；本轮未执行其外部依赖 |

### 根因与设计决定

**不是整个项目都没有fixture机制。** 缺陷是各机制的作用域与资源所有权未接成完整契约：前置helper、Case、进程清理、变异代码隔离各管理一部分，case又在共同系统临时目录创建不归外层管理的资源。

1. R01的`tempDir/setup`共享了构造代码，却仍按每次调用重造源库/快照/批次。其他Node族也有局部helper，不能把“统一函数”当作“只初始化一次”。
2. 已安装Mutator的`runner.py:88`继承环境，`workers.py:319`对每站点运行给定命令，`:446`只删除代码overlay；R01曾给每个站点同一整组snapshot/capture/CLI测试命令。代码隔离并未涵盖测试在系统TMPDIR中的数据。最后一次185站点并不是185份新基础数据的需求。
3. 并发上限只限制同时执行数，不能消除累计重建。把beforeAll放进每个反复启动的子进程同样不解决外层重复。
4. 正常路径末尾删除、超时返回成功或忽略cleanup错误，均无法证明资源已归还；当前Mutator把超时/任意非零视作killed，也不能独自区分基础设施失败。
5. “运行失败就保留整套临时库”和“退出时删除所有artifacts”都不成立。合成scratch、不可变模板、借用资源、构建缓存与必须保留的原始证据需要不同所有者和保留规则。

目标设计唯一维护于 [quality-gates §2.5](../../docs/engineering/quality-gates.md)：外层运行负责公共前置和退出；相同fixture规格在运行内初始化一次；worker隔离可变运行态；case只获得事务、最小数据差异或确需的可写副本。变异选择回到真实受测职责，完整集成验证作为独立阶段。

### 新实体/机制查重裁决

| 拟解决问题 | 已存在机制 | 裁决 |
|---|---|---|
| 全仓测试调度/结果平台 | Mix、Node test、Vitest、Rust、quality gates/acceptance/verdict | **不新建**框架、发现器或第二结果台账；现役入口接同一作用域 |
| 统一初始化与退出 | test_env.sh、process_tree.sh、native_app_ownership、框架hooks | **扩展现有owner**，补开始/借用/结束责任；不新增后台资源服务 |
| Node资源fixture适配 | test_env.test.mjs里的tempDir(t)、各域已有fixture helper | **提取并退役重复实现**；若需薄JS适配只放现有scripts/lib并登记，不另建目录树/DSL；不得从`.test.mjs`导入触发别的测试 |
| DB共享与隔离 | DataCase/Sandbox、NOVEL_TEST_DB_DIR、PID/partition、完整快照owner | **复用**；共享不可变模板，隔离事务/写入者；不新建通用备份/数据库池框架 |
| fixture规格与指纹 | 现有schema/seed/builder、manifest/source hash、构建指纹 | **复用现有来源**，只在运行内按实际输入派生；不新建跨日缓存服务或平行fixture注册表 |
| 运行所有权元数据 | 既有artifact tag、PID/路径、native run/cleanup证据，当前散落的目录变量 | **补最小缺口**：拥有/借用、父运行、规范路径、进程身份、保留类别；附着现有上下文/证据，不写产品AgentRun/DB。字段在实际消费者处同批迁移，不预造通用状态机 |

### 实施顺序与不缩水的退出条件

以下是本任务后续计划，**本轮未实施**。每步可以独立review/commit，但不能以局部helper完成关闭B84。

| 开工七问 | 本任务设计答案 |
|---|---|
| Contract | quality-gates §2.5、测试规范§5.7及既有test_env/Case/Sandbox/场景manifest；不改产品契约或授权语义 |
| Invariant | 不重复构造无必要基础环境；可变状态不串例；借用作者资源不被改/删；原始证据不丢；基础设施失败不冒充PASS/killed |
| Boundary | 测试支撑、测试配置、既有scripts入口、Vitest/Rust测试区与CI；生产行为、模型Prompt、作品Schema不在本任务写域 |
| Consumer | 现役Mix/Node/Vitest/Cargo测试命令、ai_static_scan/quality_accept/native batch；先让已有调用者消费统一作用域，不建未来消费者 |
| Proof | 初始化/租用/退出记录与外部文件/进程观察共同核对；纯集合零DB初始化、规格基准每run一次、写入隔离、异常与取消后无净增owned scratch；全回归覆盖不降 |
| Acceptance Driver | 机制用既有helper测试及受控子进程验证；改变原生runner时由既有真实Tauri外部driver验证owned实例启动/取消/退出和证据保留。产品验收感知新增必须为no |
| Exploration | 不物化作品要素、不改变模型作品知识获取，不适用；真实模型场景仍按其原slice证明Base/Observation/引用，本任务不能代签 |

本轮设计审查只验证来源、职责、复用和文档接线；上表运行证明留在后续实施步骤，不能由静态表格签署。

| 步骤 | 现有落点与范围 | 必须证明 |
|---|---|---|
| A0 审查与设计 | 本节、quality-gates §2.5、测试规范及既有索引 | 各语言/入口事实、复用裁决、作用域和验收边界可定位；不把静态证据当运行PASS |
| A1 统一运行责任 | test_env.sh及直接调用者、根Mix/现有框架入口、现有进程/原生归属helper | 裸入口与嵌套入口都有明确owner；同scope不重复初始化；借用路径不被reset/delete；故障退出不能假成功 |
| A2 Node fixture与验证粒度 | scripts各测试族、quality/native_ui既有pure owners/fixtures | 纯规则零DB/服务初始化；重型源模板按规格每run一次；仅有必要可写状态重置；先覆盖R01和quality/原生证据族，再按全仓清单迁移，不能停在R01 |
| A3 后端与Rust隔离 | DataCase、application/web support、test_helper、config/test、Rust现有测试模块 | Sandbox复用，拥有的后台任务先于owner结束；Application env等不串例；Rust断言失败也释放；保持现有依赖方向和纯novel_test边界 |
| A4 前端/场景/探针接入 | Vitest配置与现有hooks，quality_accept/slice_verify/tauri/native batch/probe/dogfood | 不给纯前端测试启动全环境；原生场景保持真实入口、独立可执行身份与证据；构建可复用，作者服务只借用；固定目录覆盖/退出吞错退役 |
| A5 集成与全量证明 | 既有CI/nightly/本地gate及B84原web慢测试范围 | 正常/断言失败/初始化失败/超时/取消/子进程被杀/宿主失联恢复；相同运行两次无净增owned scratch；并行隔离、必要证据不丢；原业务测试和真实场景覆盖不降 |

资源验收同时记录初始化次数、工作副本/事务数、资源峰值与退出残留，不能只量“删完剩多少”。纯变异点增加不应增加基础环境初始化数；真实修改文件/跨进程行为需要的可写副本仍允许，但要证明其必要性与有界生命周期。预算在小规模实测后确定，不以任意阈值、扩大磁盘或降低测试覆盖代替设计。

**尚未验证**：本轮没有运行故障注入、并行隔离、跨平台、真实UI或性能测量；473文件清单是源码普查，不是逐断言语义认证。57个文件命中临时资源关键词只是审查线索。原web慢测试的历史耗时不作为当前重测结果，所有既有债务保持开放。系统临时目录历史残留未删除，全局工具/配置未修改。

原生runner还包含macOS Keychain专项初始化（`tauri_slice_verify.sh:727`起）。更换HOME/路径不自动证明系统用户域状态隔离；其实际影响和恢复须在A4单独按平台事实核实，本轮未执行。统一scope不能自动授予修改系统偏好或密钥配置的权限。

### A0交付与校验

- 入口与fixture清单、根因、查重裁决及A1–A5计划见本节；唯一环境设计在quality-gates §2.5，测试规范§5.7与索引已接入。
- 证据目录 `artifacts/b84-test-system-audit/20261113/`：`source-inventory.json`为全仓文件普查，`source-anchors.json`绑定关键路径/行号/源码哈希，`worker-results.json`保留worker失败事实，`validation.json`记录文档检查。
- `git diff --check`、`node scripts/next_task_check.mjs --open`退出0；改动文档本地链接均存在，1378个实施源码/配置文件与本次审查前指纹一致。全仓文档标记扫描的24处占位相关匹配及13处旧slice范围匹配均在既有未改正文中，不据此改写历史文档或扩大本次范围。
- 本次没有执行测试/编译/变异/模型/页面，没有删除残留或改全局工具。A0完成只证明审查和设计交付，不能关闭B84实施，也不能给R01工程门签通过。
- 文档提交沿用Git hooks、未跳过；lefthook缺仓库配置的提示如上登记。实际通过的是本节列明的手动文档/索引/指纹核对，未声称pre-commit替代完整工程验证。

### A1/A2 首个实施闭环：Node质量manifest（2026-11-14 开始）

作者明确“开始”，授权进入既定实施顺序。首批不是只加清理：贯通现有Shell入口 → 运行作用域 → 只读fixture复用 → 纯规则/IO测试分别消费 → 统一退出。完整B84范围仍为A1–A5，本checkpoint不代替后端、Rust、前端及原生场景的后续接入。

- **Contract/Invariant**：消费quality-gates §2.5及既有B41 manifest语义；纯判定不触发文件/子进程，外部资源基础规格只初始化一次，可变差异隔离，嵌套调用不删除父作用域，借用资料与原始证据不变。
- **Boundary/Consumer**：仅scripts测试支撑、quality manifest族与现有工程入口；`quality_manifest_check.sh/manifest_cli.mjs`、Node测试、`ai_static_scan.sh`、`task_done.sh`及既有CI步骤是真实消费者。产品lib、作品Schema、Provider、Frontend UI均不修改。
- **Proof/Acceptance Driver**：从真实CLI与Node子进程验证：两次/并发子进程复用同一规格、纯规则零外部环境构建、必要可写副本互不污染、正常/断言失败/初始化失败/取消/子进程退出时owned scratch回收。这个机制checkpoint不启动页面；native入口变更的真实Tauri证明仍在A4/A5，不能代签。
- **Exploration**：不改变作品知识或模型请求，不适用。

本批实体审核：`test_env.sh`已有前置，缺Node运行/fixture薄适配，允许在既有`scripts/lib/`增加`test_env.mjs`作为同一契约的适配（不是新框架/调度器/结果平台）；manifest测试已有`minimalManifest/buildFixtureProject`，提取到同目录fixture owner并删旧复制；IO测试另文件承接原真实读取/YAML/文件存在性反例，纯测试保留在原邻接文件。`loadProject`增加必要的目录/driver存在性观察供既有`validateProject`消费，禁止另建第二Project/registry。删除仅为测试绕过IO的`skipExternalChecks`分支，真实`validate()`仍完整执行原外部检查。

运行身份与scratch只在测试层；复用只读文件fixture以相对路径和内容作为规格，不依赖被测实现生成期望。纯内存值的构造/拷贝是用例输入，不为其引入跨进程缓存；“初始化一次”针对外部基础环境。宿主SIGKILL后的遗留恢复、其他语言入口及全量运行验证仍需在后续checkpoint完成，不把首批正常退出验证外推。

开工`mix compile`退出0，相关WIP文件已备份并记录指纹于 `artifacts/b84-test-system/20261114/a1-manifest/`。先有界红绿验证，不运行整组旧变异或模型采集，不安装依赖、不改全局工具。

#### 首批机制验收 checkpoint（2026-11-14）

实现已接入 `test_env.sh`、Node scope、manifest reader/pure validator 与现有 CI 入口。fixture 的唯一初始化权必须在构建前取得；竞争者只等待结果，不能各自构造后丢弃副本。leader 已用两个真实进程的 payload 写入计数核对该约束，并从 CLI 外部核对正常/失败退出、后台后代进程、清理失败时实际退出码与归档的一致性。证据均在上述目录；未运行旧 R01 大矩阵或新增模型采集。

审查中曾出现“66例通过但仍有真实缺口”，以下反例均已修复并复验；保留红态，不能用早期测试通过数代替验收：

| 缺口 | 独立反例与修复归属 |
|---|---|
| 超时后取消覆盖退出结果 | 红态 `leader-acceptance/timeout-then-cancel.json`；已删除重复可变的 `stopCode`，从已有事实派生。绿态 `final-contracts/green/timeout-then-cancel.json` 为124且子进程已结束、scope已回收。 |
| 裸 Node 入口初始化失败遗留 scope | 初始化移入现有 `before/after`，after检验cleanup事实。红态 `leader-acceptance/direct-initialization-failure.json` 曾残留1目录；leader复验 `direct-initialization-failure-green.json` 为预期非零且0残留。清理失败不再误报PASS；零IO边界探针的临时bin也归文件scope持有。 |
| 变异存活误判为等价，及新增 helper 漏选 | leader的 `driver-survivor-counterexample.json` 推翻早期等价结论；已补合法dogfood/e2e正例，相关变异被击杀。21个可达的新/改纯helper完整列入 `final-contracts/manifest-mutation-selection.json`，含零站点函数，不隐去未执行点。 |
| 默认工程入口绕过owner | worker直接运行旧扫描入口后出现新临时DB，见 `leader-acceptance/unscoped-scan-db.json`。现有helper新增薄委托 `novel_node_test_scope_ensure`，实际消费者是 `ai_static_scan.sh` / `task_done.sh`；复用Node借用校验，不复制marker解析、trap或进程树。两入口在资源初始化前申请/借用，同scope不重复申请，保留参数/退出码、父scope和显式DB。`engineering-entry/`保存真实Shell/Node及外部fake工具的红绿证据，不将其称为完整扫描。 |

审查同时退役为指标而建的 `named_error.mjs` 工厂，保留各 owner 的标准 Error 子类；两个短构造器是语言样板，不是重复业务政策。生命周期逻辑按实际职责组织，不以拆出大量单表达式函数满足 CRAP。manifest 的纯测试不构造目录/假可执行文件；零 IO 的边界证明移到现有 IO 测试，不随每个纯规则变异重复执行。

定稿后的合并局部回归：`node --test --test-concurrency=1 scripts/lib/test_env.test.mjs scripts/lib/test_env_scope.test.mjs scripts/lib/quality/manifest.test.mjs scripts/lib/quality/manifest_io.test.mjs`，**78/78，0失败/跳过，退出0**，27.1秒；日志 `leader-acceptance/all-tests.log`。leader另从真实CLI复验成功、child失败、cleanup失败、双重失败的退出/归档一致性及正常退出后的孙进程回收（`leader-acceptance/result.json`）。真实manifest CLI仍执行外部检查，不恢复测试绕过开关；现有CI全glob未删减，但干净CI的AU15等既有债务仍在本任务后续范围，未声称该完整glob已经通过。

质量证明按实际范围记录：manifest纯规则42个已执行点中40个击杀、2个在合法非空entrypoint值域下等价的`?? → ||`存活；`checkScenarioManifest`另2个消息定位站点未执行，A2仍需核对其真实parser值域/相应IO证明，不能说全文件变异通过。scope的五个关键函数16点中15个击杀，1个`state.closed=true → false`仅在失败后再次close时有重试差异；现役消费者每个scope只关闭一次，正常/借用重复关闭结果一致，保留该限定解释，不伪报击杀。完整原始输出在 `final-contracts/`，退出3与基线/环境错误均保留。

CRAP采用**未改写的Node标准完整测试LCOV**（包含CLI `main` 33次命中），默认保留BRDA，经leader独立调用crapper核对，本批新/改完整函数最高9，严格小于10。`leader-acceptance/crapper-native/review.json`是有效复核。worker自行按“行号/ordinal”合并多次CLI覆盖会错配分支，随后删除BRDA的派生也不作为验收依据；无需为这个采集错误再加壳函数或重复CLI矩阵。五个高于10的manifest既有函数体经与开工备份逐项比对未变，仍是开放债务。Dryer保留两个标准Error构造器的1.00样板命中及语义说明，不新建工厂刷零。

提交收口走现有真实入口 `bash scripts/task_done.sh --top 10`，内部完整执行 `bash scripts/ai_static_scan.sh --top 10`，结果、目录前后核对与task-done manifest绑定于 `leader-acceptance/final-gate-result.json`。Semgrep命中R01合成测试的固定零值赋值，经来源审查登记为误报，未改测试躲扫描；既有六个gitleaks历史处置沿用且保留原始扫描事实。

**本checkpoint不关闭B84。** A1/A2其余Node测试族与重型SQLite fixture迁移、A3后端/Rust/前端入口、A4真实原生场景、A5宿主SIGKILL恢复/完整门禁与跨平台验证仍开放。Windows进程树收口明确未支持，不外推本机成功。历史约149GiB残留未清理，未恢复旧R01大变异或模型采集。

### A2 下一实施单元：质量测试自足与统一失败传播（2026-11-14 开始）

首批已本地提交 `57b5abb6`，未推送。本单元消费同一scope，不另建框架：

- **Contract/Invariant**：quality-gates §2.5、B42 §10.1准备报告的原有schema与只读边界。测试不依赖私人artifacts/预建repo/tmp；未知前置不得被判ready；cleanup异常不能因为调用者漏检查返回值而变成PASS。
- **Boundary/Consumer**：现有 `au15_preregistration_check.mjs`、两个quality测试文件、既有Node scope及其当前消费者；CI的quality parser集合和准备报告CLI是消费者。产品、AU-15真实场景、Splash采集及旧原始证据均不修改。
- **Proof/Acceptance Driver**：沿真实CLI、Node hooks及受控文件输入验证；使用自足合成预注册/场景/文件存在性，保留缺文件/坏JSON/YAML/预算不符/前置未知/拒绝覆盖等反例，并验证父scope与原始资料不变。该测试支撑checkpoint不代替产品页面验收。
- **Exploration**：不物化作品要素或改变模型输入，不适用。

设计审核：`au15_preregistration_check`已有唯一owner；在原文件分离reader、纯判定、writer，增加明确的项目根输入，测试根与输出均在现有scope内，不提取第二个准备报告模块。YAML复用 `manifest.mjs` 的标准解析桥，不再正则解析YAML字段。模型/供应商检查对照输入声明，不把固定Strata字符串视作通用正确性；报告仍仅审查旧v1准备材料，不据此声称当前Splash计划就绪或授予运行权限。前置要求的存在不证明已经满足，缺满足证据为unknown，整体不ready；旧v1无独立frozen字段，不为满足测试发明字段。

统一退出的API收敛：现有 `close()` 将清理失败作为异常传播；CLI在唯一finalization边界把异常转为非零及保留原始child失败事实，Node `after`自然失败。迁移所有当前调用者，退役各测试文件重复检查soft-error返回值的做法；不新增Node fixture DSL/Case类或兼容别名。初始化继续在框架before生命周期内，借用资源只归还。

重型SQLite/快照fixture的下一步设计，以 `artifacts/b84-test-system/20261114/a2-node-fixtures/` 的现有builder/输入规格/消费者采集为依据；尚未批准新的builder接口或实现，不能从“都使用SQLite”推导可以共享同一规格。

实施与复核：公共close失败改为异常，成功关闭幂等，CLI在唯一出口保留child失败并转录cleanup错误；各Node after不再重复解释soft-error。准备检查器在原owner内分离reader/纯判定/writer/CLI，用标准YAML桥和明确的 `--root`；两测试共享独立合成输入，新增文件已在原索引登记。身份核对包括已声明的setup.provider；预算只称符合v1约定，不伪造冻结；资源窗口的条件声明不冒充满足/未满足，仍为unknown；来源status原样转录但不授予完成信用。`evidence_chain`输出归scope，不预建repo/tmp。产品、真实预注册和原生batch未修改。

证据根 `artifacts/b84-test-system/20261114/a2-quality/`：

- leader的 `leader-review/unknown-ready-counterexample.json` 证明旧checker四项unknown却ready；`declaration-counterexamples.json`证明setup.provider冲突漏检及条件词误报blocked。修正后的对照见 `review-1/feedback-closure.json`、`review-2/feedback-probe.json`，不把旧测试期望视为权威。
- `review-2/` 的IO证明使用真正 `node --import <固定preload> <CHECKER> --root <owned>`，经过argv/main guard/process.exitCode；14次受控CLI调用无意外越界，另有真实CLI指向repo根的拒绝反例、静态named fs绑定负控制及自有路径允许控制。review-1仅调用main的证据保留为函数级IO，不能冒充CLI。测试不再读取真实报告求hash；测试外只读保全观察与测试依赖分开。
- leader在共享run串行两次启动IO文件，复现固定 `guard-*.jsonl` 串扰（`leader-clean/repeat-red/`）。现在固定preload经同一materialize owner物化一次，各文件进程的可变日志/哨兵进入独有worker叶子；after释放叶子后再close/归还scope。`review-3/result-green.json`为串行2次、并行2进程各17/17，父marker/sentinel与模板不变、worker目录无净增；leader独立串行复验亦为两次exit0（`leader-clean/repeat-io-result.json`）。
- **干净源码环境完整quality集合**：以 `57b5abb6` + 本批代码建立一次本地隔离源码副本，起点无私有artifacts与repo/tmp；24文件、338测试，**325通过/0失败/13既有历史证据缺失跳过**，6.8秒，未过滤集合或新增skip。副本与所属scope已回收。来源hash/命令/原始输出在 `leader-clean/result.json`、`quality-tests.log`；之后只有上述IO测试生命周期调整，SUT、断言集合与其余来源未变，按串行/并行专项补验，不重跑未变化的大集合。
- 局部门：scope 55/55、AU15纯/IO 28/28；标准单次Node原生LCOV保留BRDA，新改完整函数最高8（close相关先前最高9），没有自定义覆盖合并。Dryer保留标准Error构造样板的真实1.00命中与语义说明。差量变异按原始清单记录：准备判定保留类型域/不可达计数的限定等价点，close转换5/5击杀，无消费者字段及包装已退役；不宣称全文件变异通过。具体来源/hash/范围见 `review-1/result.json` 与 `review-2/result.json`。

本单元提交收口仍走现有 `bash scripts/task_done.sh --top 10`（内部完整静态扫描），最终记录在 `leader-final/result.json`；这里的测试支撑机制证明不替代A3/A4/A5或真实模型/页面验收。

后续迁移的边界裁决：采集清单中的“非目标”仅是worker对非SQLite类别的标签，**不采纳为B84范围排除**；日志/文本、native_ui_wait等仍在A2。局部 `writeSource/createSourceDb` 已是现有builder，应审核后提取/复用，不能说“没有共享builder”就自由另造一套。snapshot的14表与capture的20表是不同测试投影，种子与列集合不能直接合并；是否符合当前真实消费者目标还要独立复核，不把现状当权威，也不把最小I/O夹具称为生产全Schema证据。纯判定先摆脱无关建库；确需文件/SQLite的反例与各类退出证明不得删除。

### A2 构造资产与首个SQLite消费者（2026-11-14 开始）

质量测试单元已本地提交 `d14a4e7a`，未推送。下面的设计由 [quality-gates §2.5.7](../../docs/engineering/quality-gates.md)统一维护；构造资产及首个SQLite消费者已实现并完成本单元工程验收，不能据此关闭A2或B84。

- **Contract/Invariant**：§2.5.7、B71 §16.9逐调用归属；纯集合不创建DB，同run同构造规格只初始化一次，回调只在获claim后运行；完整payload和指纹原子发布，借用原始资料不动，可写case隔离。
- **Boundary/Consumer**：扩展现有 `test_env.mjs`；将 `authoring_call_evidence.test.mjs` 的1个SQLite用例移到邻接IO测试，其余纯判定留原文件；真实消费者为已有 `readProviderRuns → joinNativeCallEvidence`，不改生产app或该证据判定语义。
- **实体查重**：唯一run/fixture owner已存在；call测试的 `scope/pair/exchange/base` 等合成数据构造器也已存在，提取为该家族fixture owner后删原复制。既有confirmation/R01 fixture不是同一规格，不能借名字合并；仅批准这一家族的纯fixture文件、SQLite fixture构造文件和邻接IO测试，均放既有fixtures/索引链，不另建框架或通用SQL builder。SQL构造复用原case实现并按实际producer字段/类型复核，不把最小查询投影称为可运行生产库。
- **Proof/Acceptance Driver**：外部进程分别重复/并发调用，观测真实builder与payload写入次数（不能只数最终目录）；同输入复用、输入变化新规格、失败不发布、发布后owner退出、模板漂移/越界、两可写副本与原始父sentinel、文件/DB关闭及退出。保留只按run读行、逐字段归属拒绝、有限模式观察的原反例。由真实Node/SQLite消费者驱动，不触发真实Tauri/模型。
- **Exploration**：不物化作品要素或改变模型请求，不适用；app全Schema及真实页面证明仍留在后续A3/A4/A5。

事实依据为 `a2-node-fixtures/consumer-review.json` 与摘要：已存在的迁移入口只启动Ecto/adapter/Repo，不启动provider；restoreSnapshot已有copy后chmod0600，不需要另修一套恢复；call读取1表，confirmation读取8表，R01两族是不同投影。合成WAL只读实验已证实辅助文件会生成，模板封存须处理此实际边界。不得改真实源或原始基线，也不在本步引入Node新特性/升级依赖。

实施中审查（未提交/未验收）：leader用真实入口证明首版仍有三个缺口：字面输入的完整集合被控制记录缩小、README.md与小写路径排序不一致，以及裸IO文件两个case各自申请run而把同规格DB构造两次。证据在 `artifacts/b84-test-system/20261114/a2-sqlite-call/leader-review/`（`literal-completeness.json`、`path-order.json`、`bare-io-lifecycle.json`）；测试退出0没有代替这些目标判据。已主动停止首版的质量循环，先修正实际作用域与独立期望，再收敛验证；中断结果不记通过，取消后未观察到owned系统scope残留。静态JSON输入的纯join用例仍应留在纯集合，不因文件加载被机械归入需建库的IO集合。

#### 第三单元复核与验证路径纠正（2026-11-14）

首版缺口已修正；之后的验证仍发生过一次违规扩大：worker `fa0906e0` 未使用外层run，在系统TMPDIR执行全段变异。取消worker后孤儿mutator仍在运行，leader核实其根PID并以既有Bash `process_tree.sh`终止，随后未发现该运行的mutator/fixture子进程。新残留最终为104个 `test-env-scope-*` 目录、4,968,448分配字节，与此前约149GiB旧残留分开。初次88目录快照与停止后104目录清单分别保留在 `leader-review/unsafe-validation-residue*.json`；leader逐项核对来源代码/owned marker、ctime、完整文件集合与lsof无占用，复核inode后按清单回收104目录，证据见 `leader-final/residue-cleanup-{preflight,result}.json`。该新前缀现为0，旧DB前缀仍161，未触碰旧R01目录。**取消worker不是子进程已收口的证据；全局工具入口的受控运行仍属A5必做项，不能以人工指令代替机制。**

leader同时拒绝为消除存活变异而删除工作副本cleanup幂等状态：`workcopy-ownership-regression.json`证明重复cleanup会删除原路径后来创建的数据。修复恢复“成功后完成、失败可重试”，在复制前建立释放责任，半途复制失败立即回收，仅当回收也失败时合并主因和清理错误。测试故障注入必须在finally恢复；stalled owner先结束，再释放父scope。SQLite用例不再以共享work目录全空作判据，只核对本case目录，并保留其他owner哨兵。此后worker限于代码修正，所有执行由leader经现有run入口完成。

当前独立证据统一在 `artifacts/b84-test-system/20261114/a2-sqlite-call/leader-final/`：

- `lifecycle-probe.json`：重复cleanup保留后来者、首文件成功后第二文件失败的半成品回收、复制/清理双失败完整传播、字面规格完整集合和大小写路径复用全部通过，owned scope已回收。
- `sqlite-lifecycle.json`：真实裸IO入口一次、同run串行两次、同run并行两进程，分别观察到**一次真实模板DatabaseSync构造**；可写副本隔离，其他owner资源/父marker未动，子进程退出后无净增scratch。计数器在外部preload观察真实构造，不只数最终目录或控制记录。
- `coverage-green/`：6个相关文件 **146/146通过、0失败**，单次标准Node原生LCOV保留BRDA。此前失败记录保留在 `coverage/`：一项新增测试漏绑TestContext已修，另两项原Shell测试明确为沙箱 `listen EPERM 127.0.0.1`（`ports-sandbox.log`），在获准本地监听的环境复验通过，未修改端口断言。
- `crapper.log`：三个本批源文件最高CRAP **9**，使用上述未改写的原生LCOV；`dryer/`使用字节一致的`.ts`镜像适配工具已知扩展名限制，阈值0.8无重复候选。
- 干净源码副本的完整quality集合与两个call消费者：**26文件、385测试，372通过/13既有历史证据缺失跳过/0失败**（`clean-quality-green.{json,log}`），起点无私有artifacts与repo/tmp，源码副本随run回收。此前同拓扑的两项负控制失败见 `clean-quality.log`：AU15 guard把整个父run作为允许根，导致run内源码副本的artifacts被放行；现只由正常调用显式放行当前工作副本，负控制缺省无豁免，并补父run内子树反例。未改SUT或放宽拒绝断言。
- 差量变异按完整变更函数分纯规格/文件生命周期/等待语义执行，源码副本及工具overlay均位于同一owned run内，每次子测试保存源码hash/输出/退出码。144个owner点+3个SQLite builder点：140项正常非零，1项自等待用50ms公开等待期限独立证明失败，2项分别复现根目录固定点/索引不推进造成的不终止；4个存活点保留契约说明（目录祖先集合已由文件集合约束、等待边界一轮poll容差、Node版本非空域、一级目录创建）。不把存活点改码刷掉，不把13个未选中的旧CLI/平台未覆盖点算本批失败或补全。具体原始退出码与限定结论见 `mutation-review.json`、`timeout-classification.json`；工具原始exit3保留，不宣称全文件100%。首次混合用例的35个强杀、源码副本缺依赖的baseline失败均不直接计绿。

最终工程门已执行既有 `bash scripts/task_done.sh --top 10`（内含完整 `bash scripts/ai_static_scan.sh --top 10`），退出0：21项原始检查20通过、1项gitleaks非零、0跳过；Top10实际7项均有既有处置（6误报、1已接受的其他开发线历史风险），阻塞数0，本批无新增待处置问题。`artifacts/task-done/20261113T234432Z/manifest.json`记录完整运行；随后仅修正文档消费者说明与本段状态，刷新manifest时复用同源扫描结果，不重跑未变化的代码集合。不跳hook、不推送；最终manifest、源文件hash、提交与临时目录检查归 `leader-final/result.json`。

本单元不改变生产证据reader/join语义、不触发模型或真实页面。confirmation、R01各族、其余Node临时资源、后端/Rust/前端/原生入口与宿主强杀恢复仍按A2–A5继续；已发现的外部工具绕过入口问题必须在该范围内闭环。

### A2 confirmation测试族（2026-11-14 开始）

上一个构造资产单元已本地提交 `af988ca`，未推送。本步承接同一§2.5契约，迁移confirmation家族，不能恢复旧R01大矩阵。既有审查清单与当前消费者共同决定范围：`authoring_confirmation_evidence.test.mjs` 含纯判定、runtime/AX/SQLite读边界；`authoring_confirmation_batch_evidence.test.mjs` 从 `verifyConfirmationBatch` 读文件/DB并写报告；既有 `fixtures/authoring_confirmation_scenarios.mjs` 提供纯事实，唯独 `testDir` 混入文件创建，缺失runtime反例会因此遗留目录。

- **Contract**：B71 §16.14 C1–C12证据归属与只读观察；quality-gates §2.5的run/fixture/case所有权、§2.5.7的两种规格和原子发布。沿用现有Node测试与owner，不增加框架、fixture registry或通用SQL生成器。
- **Invariant**：纯计算不申请文件环境；同run同规格模板只构造一次；真实reader/批次报告依然读所声明的文件和SQL行，缺失/污染反例不得被默认值掩盖；模板只读、mutable copy互不影响，异常与断言失败也必须释放case资源和恢复mock。
- **Boundary/Consumer**：只改该家族测试和fixture，消费已有 `evaluateConfirmation`、`observeConfirmationRuntime`、`scanAuthorVisibleBatch`、`readConfirmationDbFacts`、`verifyConfirmationBatch`；不改这些证据判定实现、生产app或R01 WIP。纯事实owner去掉IO职责，IO用例迁到邻接文件；已有batch测试继续承接完整报告证明。
- **实体查重/设计**：复用现有 `schemaSql/insertRows/writeDatabase/writeBatch/runtimeFixture`，审核后收敛进该家族唯一IO fixture模块；正常8表DDL采用既有batch查询投影，reader与batch使用独立且有真实消费者的seed规格，不因都用SQLite就和call/R01合并。缺表、少帧、缺日志等反例从正常模板的case副本显式变更，不每case重建Schema。模板保留固定wire/canon/AX/PNG/合成app文件；当前case的绝对app路径、ready时间与相关heartbeat由现有批次装配在副本层完成，不能封存staging绝对路径或以动态时间把相同静态资产变成不同规格。DB连接finally关闭，合成模板采用无WAL sidecar的DELETE方式；作者源库不动。
- **Proof**：先保存现有两文件基线；保留所有原有判据/缺失反例。纯集合零目录/DB构造；公开DB reader验证真实行、顺序、JSON字节与计数；同run串行/并发进程通过真实构造和写入观察证明固定模板一次、两个case修改互不污染、父资源不动、报告只落owned副本、正常/失败退出无净增。缺失runtime且实际日志存在的反例保留在IO集合，不用不存在路径替代它而缩小证明。
- **Acceptance Driver**：外部Node进程驱动现有公开reader/`verifyConfirmationBatch`，文件/SQLite/产出报告均真实；OS进程观察沿用既有测试边界替身，只证明观察接线，不能冒充真实Tauri/模型场景。产品验收感知新增为no。
- **Exploration**：不物化作品知识、不改变模型请求，不适用；真实页面与全系统作用域仍由后续A3–A5闭环。

本步批准新增该家族邻接IO测试文件和一个IO fixture模块，并同步既有README；新接口只服务这些现有消费者。worker仍负责限定代码实现，leader负责运行验证；任何验证必须在现有run入口内，纯/IO/并发用例按目标职责选择，不再把全部集成场景绑到每个纯函数变异上。

实施复核：首轮69/69及外部六场景均通过；IO/批次按需物化后，pure/AX-only/git-only零建库，共享run串行及并发各2个真实8表构造、8个静态规格、28连接全部关闭，老化2小时模板复用及初始化失败退出均成立。leader随后以真实批次测试入口同时注入断言/cleanup失败，`a2-confirmation/leader/dual-failure-red.log`只输出cleanup，原始断言被局部finally遮掉；Node原生after双错误探针也不能替代完整错误传播证据。经查重现有owner只有 `createWorkingCopy` 与私有 `failureWithCleanup`、没有同步使用组合器，因此本步补充批准§2.5.7的 `withWorkingCopy`，仅服务当前两个同步测试消费者并复用现有创建/幂等清理/错误组合，不另建退出体系。对应所有权与双失败用例由现有 `test_env_scope.test.mjs`承接。

#### confirmation实施与局部验收

证据落点：`artifacts/b84-test-system/20261114/a2-confirmation/leader/`，以 `lifecycle-owner/`、`coverage-owner/`、`mutation-owner/` 为当前来源；此前记录保留为阶段证据，不混算分数。

- 既有纯事实owner去掉 `testDir`；51个纯测试不创建scope/文件环境或DB。7个真实IO测试按实际消费者惰性物化，AX-only两用例只读5个明确文本规格，0 DB、0可写副本；仅Git mock对照也不建批次模板。完整批次反例从正常副本删文件/帧/表，writer与reader语义均未改。
- 正常模板按既有8表投影/真实seed复用同一写库实现。reader的JSON字节、时间/id排序、计数与缺表反例保留；batch报告、源/子run归属、作者字节和缺失反例保留。真实callback/cleanup双故障现在同时作为标准AggregateError到达实际批次测试入口（`dual-failure-result.json`）；嵌套副本内层先释放、外层仍可用，最终两者回收。
- 当前confirmation集合70/70（比原67增加缺runtime独立IO边界、双副本隔离及双故障证明）；干净HEAD加本批源码的本地副本同样通过70/70。加完整scope集合的单次原生coverage为 **129/129、0失败**；同步副本相关定向8/8通过，LCOV未改写/未删BRDA。
- `lifecycle-owner/result.json`六场景：pure/AX-only/git-only均0建库；同run串行两次（含模板mtime老化2小时）和并行两进程，各只构造reader/batch两份8表库、发布8个静态规格，28次连接/28次关闭，30个必要工作叶子在退出后无残留，父marker/其它owner哨兵不变；注入建库失败时只尝试一次、关闭已打开连接、没有发布半成品或遗留case副本。
- `withWorkingCopy`只增加当前同步使用组合，复用既有创建/cleanup/双错误组合，不改原API的现役消费者。移除模板中会被case整文件覆写的ready/heartbeat；**保留ID回退**，因为当前interactions/provider_runs/decision_traces seed仍有缺id行，不因变异存活误删有效逻辑。
- CRAP最高9，新批次装配函数按transport职责拆分后为8；Dryer对字节一致镜像、阈值0.8无重复。夹具变异38点：25击杀、13存活、0未覆盖，所有39次子运行有退出码，无环境失败/超时冒充kill；存活按合法值域、合成opaque id、等待事件非计时判据载荷及实际IO调用域分别解释（`mutation-review.json`），原始exit3保留。新增同步owner函数工具可识别变异点为0，依靠正常/单失败/双失败和真实消费者反例证明，不捏造分数。

最终已执行 `bash scripts/task_done.sh --top 10`（内含完整静态扫描），退出0；完整运行manifest为 `artifacts/task-done/20261114T003549Z/manifest.json`。21项原始检查20通过、1项gitleaks非零、0跳过；Top10实际7项均有既有处置（6误报、1已接受的其他开发线历史风险），0阻塞，本批没有新增待处理发现。之后仅本段/状态的文档更新，刷新manifest复用同源完整扫描，不重复未变化的代码验证。最终manifest、源hash、范围及本地提交事实见 `leader/result.json`。

尚不签B84或A2完成；R01与其他Node测试族、后端/Rust、前端/原生、宿主失联恢复与原web慢测试仍未闭环。

### A2 R01快照族与启动清单事实来源（2026-11-14 开始）

confirmation单元已本地提交 `88b3e1cf`，未推送。R01消费者和测试仍属于原R01未提交整体，已保存8个相关文件的原始源码/指纹于 `artifacts/b84-test-system/20261114/a2-r01-snapshot/before/`、`source-before.json`；本步不能单独提交缺少消费者的R01测试片段，通用owner既有提交不回滚。capture的20表家族仍是下一单元，不与本步14表源投影合并。

**独立目标反例先于迁移**：当前 `preflightNative`直接信任snapshot JSON的`run_inventory`，既有纯测试还保护“缺inventory按空事实处理”。leader以现有合成源构造器创建含durable run与RUNNING task的数据库，原清单会被拒绝；仅将JSON清单改成null、DB字节/hash不变，实际预检返回ok及0任务。有效证据为 `inventory-origin-red.{json,log}`，不是推断历史真实批次曾触发该问题。三份`inventory-probe-invalid-*`只是探针路径未满足manifest契约的设置失败，不计产品结论；合法路径的探针scope及专属空父目录均已回收，未访问原作者DB/日志或启动应用。

- **Contract/Invariant**：R01完整副本、源不变、作者数据保护与不意外恢复旧任务；同run同源规格只构造一次，纯运行清单判断0文件环境；空表的实测0与缺失/伪造声明分开，实际数据库是安全判断的来源，声明须与事实一致。
- **Boundary/Consumer**：复用 `request_cost_snapshot.mjs` 已有runInventory读取和纯assert判定，在现有owner内导出/命名清楚的实际DB读取入口，服务create/restore/preflight/prepare的当前消费者，不复制第二套清单扫描。preflight读取实际work DB，restore核对实际DB与记录，prepare核对source及实际batch的安全事实；完整复制本身不因源中含旧任务而改写数据。生产app、Prompt、IR、Provider行为不改，不启动模型或真实页面。
- **设计与查重**：删除无实际消费者的“清单缺失即空/关键运行表缺失即空”回退；在实际文件/DB边界揭示错误，不给纯内部函数堆不可达类型拦截。既有纯规则测试保留安全实测0/任意数量终止task与非终止/未知状态反例，退役缺失清单被当安全的错误期待；真实IO增加缺失和完整伪空JSON、声明与实际不一致、关键表缺失、实际batch被改成危险任务等反例。
- **fixture**：提取既有writeSource到同族fixture，复用materializeFixture，14表源模板DELETE封存/finally关闭；纯与IO邻接分开。正常源只读共享，需要改源的case才取隔离副本；实际快照/恢复输出使用run/work下必要case叶子并预先绑定Node TestContext退出，不为分配输出目录伪造空fixture。write/rename/reconcile的连接含部分初始化失败均须关闭。按真实消费者核对种子枚举，普通种子不冒充完整生产Schema；另保留明确的opaque字节/未知值透传证明，不清洗源数据。与20表capture不合并、不新建SQL框架。
- **Proof**：保留全部完整字节副本、其他作品、逐表行数、BLOB UUID/引用原始行、声明setup delta、同tick/时间回退等证明；源与副本字节/hash至少一条由Node crypto/Buffer独立核对，不能只用SUT自己的hash当oracle。使用实际preflight/restore/prepare入口验证JSON不能替代DB；使用构造/写入计数与串行/并发/失败出口证明模板复用及无净增。R01中其它仍混合的capture测试只做受影响的定向验证，其完整资源迁移随后接续，不恢复旧大变异。
- **Acceptance Driver**：外部Node进程、真实文件/SQLite及现有公开诊断入口；产品验收感知新增no。这里只签诊断与测试机制，真实模型基线仍使用既有3/10/20轮证据，不重新采集或代签产品改进。
- **Exploration**：不物化作品知识或改变模型请求，不适用。

`active-metadata-shapes.json`已核实：原冻结目录名real-v2中的原manifest实际是snapshot/v1，保持原字节；当前rebuild从其冻结full.sqlite3生成snapshot/v2，不应把v1直接接入新启动入口或回填它。formal-before manifest已有业务hash与引用签名。原证据和当前运行契约须区分，任何进一步退役须核实真实消费者，不为改测试改写冻结资料。

#### 快照族实施与验收 checkpoint（R01整体仍为WIP）

当前边界已实现：`readRunInventory`复用原SQL读取，关键运行表缺失直接失败；JSON schema/清单声明检查集中于同一私有读取器，两条现有公开入口按各自路径委托。纯安全规则只消费run mode/task状态；声明结构不是DB观察。preflight与prepare以实际库判断并对账；restore目标是将要启动的batch DB，复制前也检查实际安全，完整备份create仍原样保留危险源、不改任务状态。

leader运行发现并修复两处测试实现错误（误把restore返回值当落盘记录、SQLite null-prototype行的内容比较），没有为通过而改SUT返回形状。随后独立真实verify故障注入证明：仅写`not_collected=run_inventory`仍会被原报告分类为pass；现已在既有`MEASUREMENT_GAPS`接通partial，既不签完整测量，也不把读库失败伪报为unsafe/model failure。原错误与修复证据分别为 `verify-inventory-read-{red,green}.{jsonl,log}`；未启动应用或模型。

最终来源在 `a2-r01-snapshot/leader/`：

- `coverage-final/`：快照纯/IO、纯报告及完整capture集合一次标准原生LCOV，**102/102通过**；受影响preflight/prepare/verify定向6/6通过。完整capture仅作为受影响回归运行一次，未放回旧全段变异。
- `resource-final/result.json`：纯2例0目录/DB；串行两次及并行两进程各25个IO用例，共用2个不同标题源规格，各只执行一次14表构造；326连接/326关闭，82个必要副本/输出叶子在退出后无残留，父marker/其它owner哨兵不变；构造故障时每规格只尝试一次、连接关闭、不发布半成品。
- 源模板改为DELETE封存，普通枚举按当前schema核实；未知枚举与16字节BLOB仍有明确原样透传反例。源/full/work的字节和hash用Node crypto/Buffer独立核对。原冻结v1 metadata及formal-before metadata的hash保持不变（`metadata-preserved.json`）；没有改写作者证据。
- `inventory-origin-green.json`证明原始“DB危险但null声明放行”的反例已转拒绝；完整伪空、声明不一致、缺运行表、危险batch、实际空表的真实IO反例均保留。缺表或读取失败在报告中为缺证/partial，已观察到危险状态才记unsafe/fail。
- Crapper四个本批相关源码最高9；Dryer原0.80重复已合并为同一JSON入口，最终阈值0.8无重复。差量变异原始exit3保留：最后JSON边界14点13击杀/1拒绝错误输入形式差异；原纯规则/IO/种子按未变函数范围复用，不能把不同运行累计成全文件分数。数值/布尔种子变化不靠镜像断言刷分，详见 `mutation-review.json`。

最终工程门已执行两次：首轮因既有合成usage零值测试从850行移到851行而产生新Semgrep指纹，阻塞数1；核对表达式和本地合成来源未变后，在原 `reports/static-scan/dispositions.json` 补新位置处置并保留旧记录，未改扫描规则或测试代码。复跑 `bash scripts/task_done.sh --top 10` 退出0，manifest为 `artifacts/task-done/20261114T022956Z/manifest.json`；21项原始检查20通过、1项gitleaks非零，Top10实际7项（6误报/1已接受历史风险），0阻塞。原失败与复跑报告均保留，见 `disposition-review.json` 与最终 `leader/result.json`。

当前不单独提交依赖原R01未提交消费者的测试碎片。capture的20表资产及其IO编排变异、其余R01工程闭环仍为下一checkpoint；本步只签上述实际证明，未签R01或B84完成。

### A2 R01 capture家族（2026-11-14 设计/开始）

事实输入为 `artifacts/b84-test-system/20261114/a2-r01-capture/design-inputs.json`、`facts-summary.md`：现有33个case，20表源builder只有一份固定DDL/seed，prepareFixture有40个静态调用点；当前每例重建源、两份snapshot镜像和batch。与14表snapshot投影不是同一Schema/seed。manifest/config/source record包含实际路径，不能直接把旧临时目录整体当跨case模板。

- **Contract/Invariant**：R01测量事实与合成fixture边界、quality-gates §2.5。纯规则零环境；同run同规格作者日志、20表源/完整快照及初始批次只构造一次；必要mutable batch与负例变更隔离；路径引用指向实际发布资源，不能遗留staging路径。缺证不当pass，初始/末态事实分别观察。
- **Boundary/Consumer**：复用当前 `makeMessages/makeRecord/makeSource/createSourceDb/prepareFixture/writeDriverLog/writeCalls/writeCheckpoints/writeCheckpointAt` 等真实factory，消费已有analyze/preflight/prepare/capture/verify/CLI main；不改产品lib、Prompt、IR、Provider，不读真实作者数据或重采模型。原33例目的/失败矩阵必须保留；已有main函数级证据不能冒充进程CLI证据。
- **资产设计**：按当前真实依赖分作者源日志（无DB）、native只读源/完整snapshot（20表）、已做固定setup的批次初始资产三类，全部走同一materialize owner。作者日志的只读消费者借用，改日志者取必要副本；源DB/snapshot正常只读共享，确需篡改snapshot的反例才复制；每个native case只复制会被写入的batch DB/记录/日志输入，并在case绑定manifest.path/sha、batch_dir等位置。固定setup从现有SQL提取，所有连接finally关闭，合成库DELETE封存；不把全部只读源/镜像随每个batch重复复制。
- **路径决策/实体查重**：现有owner内部已经计算最终target，缺的是向builder提供只读发布定位。仅批准§2.5.7的第二个publicationDir参数，供本族在staging内序列化正确的发布路径；禁止在publish后修模板或预建目标目录，不复制digest/目录计算。复用现有纯manifest fixture组成所需元数据，不把其最小样本整份当真实capture输入。native manifest的冻结源规范引用与传给preflight的实际隔离副本位置是不同角色，按现有hash绑定，不改SUT路径规则或读取真实冻结路径。
- **前后状态**：旧writeCheckpoints在调用后取一次末态canon，再同时写start/final，并把实际2行memory写成0；正常fixture不能继续自证这组矛盾值。复用现有checkpoint helper，在初始批次阶段保存真正的初始DB/日志观察，再在case写入/变更后观察末态；行数取实际DB，不只把0硬改2；保留明确的合成时序/显式at场景，禁止把末态倒填初态。真正captureBatch的IO测试仍验证公开producer，独立断言初始/末态计数与受控变更，避免producer/consumer共享错误仍自洽。
- **Proof/Acceptance Driver**：原33例迁移为纯/IO并保留全部反例，外部Node入口验证source/快照/批次基准构造与必要副本数、串行/并行复用、模板/父哨兵不变、异常退出/连接关闭/无残留；capture的IO变异在该迁移后才执行。真实页面/模型不在此机制checkpoint代签，产品新增验收感知为no。
- **Exploration**：不物化作品知识或改变模型请求，不适用。全B84及R01原工程闭环仍开放。

本步批准本族纯fixture与IO fixture模块、邻接capture IO测试，以及上述现有owner参数扩展；均须先复用/搬迁已有定义并更新既有索引，不引入通用测试编排器、场景注册表、SQL生成器或未来状态机。实现前保存当前修复后的R01源码指纹；worker只做限定代码实现，leader统一运行验收。

#### capture实施与局部验收 checkpoint（2026-11-14）

当前证据唯一落点为 `artifacts/b84-test-system/20261114/a2-r01-capture/leader/`，最终来源和限定结论见 `result.json`。worker负责限定源码迁移，leader审查并经既有run入口执行验收。该单元收口，不继续扩展同一族的验证矩阵；接续A3后端生命周期设计/实施，其余A2消费者仍保留在原清单。

- 3个资产域落为4个实际规格：固定作者日志、20表源/完整快照、冻结native manifest、已做固定setup的初始batch。全部复用同一 `materializeFixture`。正常case仅复制可写batch；需改日志/快照的反例才复制该资源。既有builder增加第二个只读定位参数 `publicationDir`，仍在staging写完后原子发布，不在发布后改模板。实际source/snapshot/restore引用均可解析，无staging路径或WAL辅助文件泄入模板。
- 原33个验收目的完整保留，拆成纯7/IO28共35例；新增两例分别证明非法rebuild入参不触碰私有文件、坏driver声明不得伪造0轮。初始/末态分别观察真实DB/日志/driver，独立断言实际memory=2、work_sessions=2、driver 0→3及LLM记录0→6；真正 `captureBatch` producer的期望不再从fixture计数器反推。计数决策收敛到一个owner。
- 干净源码副本曾暴露 `rebuildSnapshot` 在拒绝非法source前先读冻结manifest，原工作树测试因存在私有artifact而掩盖了问题。现有snapshot owner的路径规则提取为 `assertFrozenFullPath`，rebuild在任何I/O前调用；SHA/WAL/合法来源等原检查保留。未复制真实artifact进测试环境，未改写原基线。
- `coverage-observation/`：合并capture/快照/报告集合 **104/104通过，0失败**，标准Node原生LCOV未改写。原owner参数扩展有发布前target不存在、发布后路径可读的实际测试；scope完整集合已在本批较早的162/162合并运行通过，之后未修改owner。
- `resource-observation/result.json`：纯7例0目录/DB；历史3例0DB。共享run串行两次与并行两进程分别只构造**1份20表源库、发布4个规格、执行3次固定DB复制**；1832次连接全部关闭，130个必要case叶子退出后回收，模板/父marker/其它owner哨兵不变。构造故障只尝试一次、关闭连接、不发布半成品。相关owned scratch及系统 `test-env-scope-*` / `ai-novel-test-run.*` 前缀均为0；旧DB前缀161保持，旧149GiB资料未清理。
- `qa-observation/`：本轮变更的三个源文件最高CRAP8.8，未变owner沿用此前最高9的证据；Dryer字节一致镜像、阈值0.8无重复。`mutation-review.json`按函数/源码hash解释证据：capture完整选定范围25点18击杀/7存活；补独立审计和零记录缺证断言后，3个相关点均击杀；重构后的两个计数函数8点全部击杀。保留只读连接权限、合法输入域可选访问、非空runtime版本域等存活说明，不删除有效约束刷分，不宣称全文件100%。初次干净副本失败和一次源码漂移后的旧行选择不计通过。
- 完整 `bash scripts/task_done.sh --top 10`（内含 `bash scripts/ai_static_scan.sh --top 10`）最终退出0，manifest为 `artifacts/task-done/20261114T042159Z/manifest.json`。首次沙箱执行因Mix.PubSub本机socket `:eperm`未能建立测试库，保留原失败，获准本地执行后通过。21项原始检查20通过、gitleaks 1项非零；Top10实际6项，5项既有误报、1项既有接受风险，0阻塞；Semgrep实际扫描了全部新capture源码，两个既有author-behavior YAML parser警告保留。没有新增扫描排除或绕过门禁。

本批未单独提交依赖R01未提交消费者的测试碎片，未推送、未启动真实模型或原生页面，未签R01或B84完成。按主阶段完整验收只关闭A0（1/6）；A1/A2部分完成，A3–A5仍开放，不能把上述局部测试通过数当作整体完成率。

### A3 Application流程资源所有权（2026-11-14 设计/开始）

承接 `a3-backend/ownership-facts.json` 与真实 `task-owner-probe.exs`：当前helper等待全部run/task，超时返回成功；终态run不退出。独立Task.Supervisor实验已证明run/caller退出不会自动结束 `async_nolink` / `start_child` 任务，不能把stop server当作资源已清空。A2 capture局部验收已收口，本步不重跑该族矩阵。

- **Contract**：quality-gates §2.5.8；现有ExUnit退出顺序、DataCase/Sandbox事务与OTP进程身份。复用 `TestAgentRunCleanup`，新增函数仅服务当前run分配/释放消费者，不建新owner实体或框架。
- **Invariant**：同次运行复用已迁移数据库，case只拥有事务；本case实际run及其派生任务先结束，Sandbox owner后结束；其他owner的阻塞任务保持存活且不被等待；超时/释放失败不签成功。
- **Boundary**：仅application测试/support及既有索引；首批10个流程模块接入DataCase与明确登记。生产lib、Provider、产品状态协议、R01 WIP和Channel尚未迁移的实际消费者不改。
- **Consumer**：character design/evolution、world building、plot outline、prose drafting/revision、judgment plan、pending revision、fact inventory、ledger reconciliation的实际 `AgentRunService.start_bounded` 调用。成功创建后立即登记实际PID；显式中途释放与退出释放复用同一路径。已有relay仍只负责真实事件转发。
- **Proof**：实际run/嵌套Task、其他owner阻塞哨兵、run先死亡仍有task、重复释放、case断言失败、Sandbox回滚次序分别验证；原业务断言不减少。故意失败的子ExUnit运行应退出非零，外层观察必须证明run/task已终止后才停止Sandbox。旧全局入口的deadline反例只证明已知机制问题，不冒充新产品发现。
- **Acceptance Driver**：既有ExUnit真实服务/SQLite入口与外部受控子进程；这是一段测试机制闭环，产品验收感知新增no，不代签真实页面或模型。
- **Exploration**：不物化作品要素、不改变模型请求，不适用。

源码备份与当前单元证据落 `artifacts/b84-test-system/20261114/a3-backend/application-owner/`。worker按ub-mode做限定代码改造，leader通过现有run入口执行编译/目标测试/故障验证及所需工程门。Channel、Rust及其余入口仍是计划内后续，不能以本步替代完整A3。

实现前独立基线：`compile-before.log`编译退出0；`baseline-flow.json`的单个真实角色演化流程1/1通过后仍有1个run server，`baseline-all.json`的10模块46/46通过后仍有44个run server（step/background各0，测试耗时3475ms）。这些记录来自已备份源码和单一隔离SQLite库，不读取真实作者数据、不调用模型；源码重载警告属于该旧版本探针，不计当前工程编译告警。`legacy-timeout-probe.log`复现无本case资源时仍等其他阻塞task，30ms期限后返回`:ok`且task存活；`nested-callers-probe.log`确认当前Elixir的实际嵌套Task携带完整caller链。以上是本次迁移的前置事实，未签修复通过。

首稿未通过leader验收：`review-all.log`为51/51、残留0，但 `review-flows-trace.log`证明原46个流程中的character steer和volume scope两个case退出时出现 `DBConnection.ConnectionError: client ... exited`，旧基线无此日志；首稿直接结束run/task会打断尚在进行的数据库操作。`deadline-red.log`的真实Task shutdown反例为期限1ms、实耗73ms、返回`:ok`，不能按worker“最终仍raise”的描述签收。设计已在§2.5.8修正为先取消派发、仅等本run在途提交到安全点，再停止；超时仍须收口owned资源并暴露失败。`assertion-failure-invalid-setup.log`仅是探针allowed_tools为空的前置失败，不计退出机制证明；已修正探针输入，后续另记有效结果。

#### Application首批实施与验收 checkpoint

- 10个模块复用既有DataCase；32个成功启动点全部登记实际run PID，原46个业务用例名称/判据保留。`pending_revision`中途读取状态后释放该PID，随后退出再次释放仍幂等。relay职责未改，没有生产测试开关或新测试框架。
- `accepted-suite.json`：**53/53、0失败，run/step/background残留均0**，两个原流程的DB断连消失。对照旧46/46通过却遗留44个run server的基线，本步证明的是资源所有权和安全退出，不能据不同用例数/调度时长宣传整体提速。
- `inflight-transaction-valid.log`与`inflight-transaction.json`：真实AgentRun的step正在SQLite事务中时触发释放，事务完成后的作品行在case内可读，DataCase结束后同一库中该行已回滚，run/task均退出。首版探针把WorkRepo不接受的输入id当成实际主键，导致读nil；`inflight-invalid-id*`及`graceful-all.log`保留该探针错误，不当产品失败。
- `deadline-green.log`及`deadline-20ms-green.log`：1ms/20ms期限下均明确报错、所属run/task均死亡；后者实际进入50ms的阻塞shutdown并在期限触发强制收口。其它owner哨兵保持存活，实际嵌套caller链与run先死后的收口由7个helper用例验证。停止操作使用短受监控进程，返回前确认它也退出。
- `accepted-failure.log`与`accepted-failure-order.json`：故意断言失败、任务拒绝结束时，原断言和清理5000ms超时同时留证；清理后owned任务0，Sandbox尚可查询，其他owner任务仍活着。ExUnit原生会丢弃第二个on_exit异常，因此只在登记回调边界增加既有Logger记录并原样重抛，不改框架、不把错误转为成功。
- helper替身已改为真实 `{:command, :cancel}` 协议，并独立断言取消消息；移除无读取消费者的测试状态。曾吞掉未知cast而仍通过的首稿不能证明取消已送达。`consumer-purpose-check.json`记录32个启动/登记点和原用例名称不变。
- **全量 `MIX_ENV=test mix check`退出0：3194测试、0失败**，含强制零警告编译、codegen/enum、编译循环、架构、ADR与I-CACHE检查。该运行开始于最终日志边界/风格收敛之前；这些后续局部变化由最终53例、双失败探针和完整扫描复验，不冒充整套再次执行。Web的196例仍耗时547.9秒，仍属下一步的真实待治理对象，未签Web慢测试解决。
- 完整 `bash scripts/task_done.sh --top 10`（含完整 `bash scripts/ai_static_scan.sh --top 10`）首轮因本批helper的两项Credo规则失败；在原函数内改隐式catch和原生comprehension后复跑退出0，Credo issues为空，格式检查通过。原始21检查20通过/gitleaks 1非零；Top10实际6项，5项既有误报/1项既有接受风险，0阻塞。两轮扫描、最终manifest与源hash归 `application-owner/result.json`。
- 本机crapper/dryer未识别Elixir源码，mutator未提供该helper的有效分析；原输出归 `tool-support/`，退出0不计CRAP/重复率/变异覆盖通过。使用真实ExUnit、故障探针、Credo与仓库工程门补充本批证据，保留工具适用性限制，不安装或伪造评分。

本批只关闭Application流程这一checkpoint；Channel现役全局等待入口、其它runtime测试、裸Mix、Rust及A4/A5仍按原范围推进。没有重采R01模型基线或改生产lib；临时资源全部经既有owned入口运行，旧系统残留与作者证据保持不动。本地提交范围/结果见同一`result.json`，不推送。

### A3 Channel作用域与全局等待退役（2026-11-14 设计/开始）

Application首批已提交 `75722dde`。本步复用既有helper继续迁移，先前全量Web为196测试/547.9秒/0失败；该数是同一次umbrella回归的实测，不与不同入口的单文件耗时直接相减。

只读输入见 `a3-backend/channel-inputs.json`：8个旧全局等待模块共有97例，约45例会启动runtime（确认/拒绝竞态另辨），生产Channel只持单个active run字段，没有完整run所有权集合。leader进一步查到另外8个现役Channel测试模块，包括旧清单未覆盖的handoff、steer、task_state等，故迁移范围为当前全部16模块，避免只清旧helper调用点。

独立前置证据：`channel-owner/phoenix-caller-before.json`使用真实Phoenix Channel与受控Task，观察到Channel已由框架关闭、其后台Task仍活且caller链指向该Channel；失败探针自行释放该Task，未遗留到下一次运行。此为生命周期机制故障注入，不冒充实际模型/UI场景。`steer-before.json`运行现有steer模块，确认其永久等待fixture是否留下run/step以及对无关全局等待的影响；完整记录以原文件为准，不把全部Web耗时先验归给一个fixture。

- **Contract**：quality-gates §2.5.9、Phoenix.ChannelTest/ExUnit原生所有权与当前AgentRun身份；实体查重复用 `TestAgentRunCleanup` 的caller匹配、停止、deadline及退出错误记录，不新建框架、transport代理或进程注册器。
- **Invariant**：case/Channel/真实run的资源有明确PID来源；caller先退出、所属任务随后退出、Sandbox最后释放；其他owner不被等待或停止；持久记录不冒充runtime；配置恢复不串例，故障退出不假成功。
- **Boundary**：16个web Channel测试、既有application测试helper及其测试/索引；生产lib、Provider、R01 WIP不改。所有当前旧await调用者迁移后退役全局入口。
- **Consumer**：真实join返回的socket.channel_pid，实际ACK/child run/start返回的run_id；手工多transport测试仍使用已有Supervisor/forwarder，仅补资源登记。live kill场景保留原故障注入与业务判据。
- **Proof**：保留原测试名称/失败矩阵；真实Channel caller退出与子任务收口、无关阻塞哨兵、断言失败/超时/配置恢复；重跑steer实际模块与全web/umbrella回归，分别记录run/task残留与耗时。新功能先按已观察反例验证，不把目录为空或测试数量本身当目标达成。
- **Acceptance Driver**：既有ExUnit实际Channel/SQLite入口与外部受控进程；产品新增验收感知no。本步不代签Tauri或模型体验验收。
- **Exploration**：不物化作品要素、不改变模型请求，不适用。

备份与本步证据为 `artifacts/b84-test-system/20261114/a3-backend/channel-owner/`。worker负责限定代码改造，leader统一通过owned运行入口执行验收。

#### Channel checkpoint 验收（2026-11-14）

16/16 个 Channel 测试模块完成迁移，`await_quiescent` 与全局遍历删除且无残留调用者；真实 `socket.channel_pid` 在 join 后由 `register_task_caller/1` 登记，退出先等该 caller 再按 `$callers` 收口派生任务。证据在 `leader-final/result.json`：

- `apps/novel_web/test/novel_web/channels/` **132/132、0失败、62.2秒**；全量 `apps/novel_web/test/` **196/196、0失败、62.2秒**，用例数与迁移前记录的196一致，耗时由547.9秒降至62.2秒（同一web入口测量）。
- 修复两处真实缺陷：`workspace_channel_renumber_recompute_test.exs:244` 函数头 `^module` 无法编译，改为独立变量加 guard；`agent_run_cleanup_test.exs:341` 的断言正则按 `inspect` 对 keyword list 的实际输出修正，保留 timeout 与 supervisor 名断言。
- 全量 `MIX_ENV=test mix check` 退出0，umbrella **3203 tests、0失败**；web仍为196例/62.2秒。
- 运行后本机 `test-env-scope-*` 与 `ai-novel-test-run.*` 前缀均为0；本checkpoint未跑真实Tauri、模型或宿主强杀。

本checkpoint只签Channel迁移与回归，不签B84、A3全部或A4/A5。

### A3 日志写出责任源头收口（2026-11-14 设计/开始）

这是Channel审查中发现的责任层缺口，纳入B84原任务，不建立平行测试框架。`logging-lifecycle-inputs.json`审计167个LogEmit出现行/36文件以及尾位置调用链，未发现现役消费者依赖返回的Task PID；未宣称静态搜索等价于全部运行行为证明。ADR-0034的独立telemetry app、字段/路径/配置键约束继续生效；历史迁移为保持时序而留下的无监督Task由同一ADR补充接续，原Accepted身份不变。

`channel-owner/logging-before.json`已证明：旧logging测试1/1通过，但telemetry配置没有恢复、novel_common被误改，随后真实LogEmit writer完成后重建了已删除的case目录。早期探针漏require宏、以及未等writer就读取目录的版本分别保留在`logging-before-invalid-probe.log`和`logging-before-unawaited.*`，不算有效否定/肯定证据。配置恢复错误由Channel迁移修；已派发的writer捕获旧dir、不受后来配置恢复影响的独立问题须在生产者层处理。

- **Contract/Invariant**：ADR-0034 B84补充、quality-gates §2.5.10；日志调用归属于其调用者，返回即完成本次写出或诊断失败；无独立Task越过作用域重新创建目录，日志IO故障不改变业务控制流。
- **Boundary/实体查重**：仅现有novel_telemetry LogEmit及其测试/说明；复用已有write_jsonl、Logger与foundation ID，不新建writer/sink/队列/flush实体，不依赖application Supervisor，不改生产Channel/Provider/作品数据。编码与行字段仍由现有owner维护。
- **Consumer**：现役Channel、application、agent及LLMLog错误报告的LogEmit调用链。没有现役Task PID消费者，不保留两套返回形态兼容；副作用命令统一`:ok`。
- **Proof**：独立文件读取证明调用返回时完整行可见；启用/禁用、IO错误、producer退出、并发可解析JSONL、原字段/关联键与配置恢复；重跑telemetry及受影响消费测试、完整后端/工程门。测试不从writer自己派生期望字段或用sleep掩盖未完成。
- **Acceptance Driver**：外部受控ExUnit/真实文件边界，产品验收感知新增no。本checkpoint不代签B84后续Tauri真实页面与全系统强杀恢复。
- **Exploration**：不物化作品知识或改变模型输入，不适用。同步IO耗时是明确取舍，验证不得声称仍与旧异步时序等价或提供fsync保证。

备份与证据落 `artifacts/b84-test-system/20261114/a3-backend/logging-owner/`，实现与验收见 `leader-final/result.json`。

#### 日志源头收口 checkpoint 验收（2026-11-14）

- `LogEmit.maybe_write_jsonl` 由未受监督的 `Task.start` 改为调用者内同步写出；`mkdir_p/File.write` 失败经既有 `Logger` 诊断且业务调用仍返回 `:ok`；`emit/__emit__` 统一为 `:ok`，未保留第二套返回值。编码失败边界与原实现一致。
- telemetry 用例覆盖返回即可读完整行、禁用不创建目录、路径被普通文件占用只留诊断、producer退出后无独立writer继续重建目录、并发行仍可解析；`MIX_ENV=test mix test apps/novel_telemetry/test/novel_telemetry/log_emit_test.exs` **6/6、0失败**。
- 契约裁决：`event`/`level`/`timestamp` 为相位保留字段；`outcome` 是业务结果字段，允许调用方显式指定（`plan_draft`/`judgment` 的 `output_validation` 依赖 `rejected`/`retry`），未指定时按phase推导。原注释声称 `outcome` 不可覆盖，与两处真实生产消费者冲突；按真实消费者修正注释与测试期望，不改生产日志字段。日志读取脚本消费 `reason_code`，不读 `outcome`。
- 全量 `MIX_ENV=test mix check` 退出0；本checkpoint不签B84、A3全部或A4/A5，也不声称仍具备旧异步时序或fsync保证。

### A3 Rust测试资源释放（2026-11-14 设计/开始）

只读事实：`frontend/src-tauri/src/lib.rs` 的 `#[cfg(test)]` 共13个用例，其中5个在系统临时目录创建资源，清理都写在断言之后（`let _ = remove_dir_all` 或 `remove_dir_all(...).unwrap()`）；panic会越过该语句。本机现有5个 `ai-novel-secrets-message-outbox-*` 空目录残留（11/11、11/12及本次基线运行），根因不是panic：`pending_message` 把 `temp_secrets_path` 返回的**文件路径**当作目录根，写入实际落在 `<tmp>/provider_secrets.json/work-a/session-a`，末尾 `remove_dir_all(root)` 只删该文件路径，外层临时目录未被清理，所以正常通过也泄漏。基线 `cargo test --locked` **13/13通过、0.41秒**，CI的platform smoke同命令是真实消费者。quality-gates §2.5.8已明确“完整A3仍包括…direct Mix入口与Rust”。

- **Contract/Invariant**：§2.5.8；用例拥有其临时目录，正常返回与断言失败/panic都必须归还；不引入新crate、Node驱动或测试开关。
- **Boundary/Consumer**：仅 `frontend/src-tauri/src/lib.rs` 的 `#[cfg(test)]` 模块与现有 `cargo test --locked`；不改产品函数、sidecar行为、Tauri配置或CI命令。
- **实体查重**：test-only `TempDir` guard（Drop复用既有`remove_dir_all`），替换5处手动清理；不新建Rust测试框架、不引入`tempfile`等新依赖。`temp_secrets_path`改为返回guard与路径，调用者持有guard到作用域结束。
- **Proof**：正常路径全绿且前后临时前缀无净增；用`catch_unwind`用例证明panic展开时Drop释放目录；既有13个断言不减少；外部运行前后核对真实目录。
- **Acceptance Driver**：真实`cargo test`与真实文件系统；产品验收感知新增no。
- **Exploration**：不涉及作品知识或模型请求，不适用。

实施前保存源码备份；worker负责限定Rust改造，leader执行`cargo test`、故障注入与前后目录核对。

#### Rust测试资源释放 checkpoint 验收（2026-11-14）

- test-only `TempDir` guard（Drop复用既有`remove_dir_all`）替换5处手动清理；`pending_message` 改用真目录根，修复“把文件路径当目录根”导致正常通过也泄漏的既有缺陷，未改变任何业务断言。
- `cargo test --locked` **14/14、0失败、0.40秒**；新增 `temp_dir_guard_removes_directory_when_test_panics` 以 `catch_unwind` 证明panic展开时目录被Drop释放；`cargo fmt --check` 通过。
- 运行前后临时前缀**无净增**：历史5个 `ai-novel-secrets-message-outbox-*` 基线保持不变，新增0；guard测试自身目录未残留（`before/residue.txt`、`after-residue.txt`）。
- 历史5个残留未删除（旧运行证据，不顺手清理）；CI platform smoke 的 `cargo test --locked` 是同一消费者，本机未执行跨平台 smoke。
- `task_done.sh --top 10` 因 `frontend/src-tauri/` 路径被文件级UI判定阻塞（要求 native slice/summary）；本批只改 `#[cfg(test)]`、无产品UI行为变化，未伪造native证据。原始失败保留在 `leader-final/task_done-blocked.log`，替代证据为完整 `ai_static_scan.sh --top 10` 与 `cargo test --locked`。该门禁分类缺口登记到A5（与既有“Git提交入口质量门接线”同族），本单元不改门禁规则。
- 本checkpoint只签Rust单测资源释放，不签A3全部、B84或A4/A5；源码备份与结果见 `artifacts/b84-test-system/20261114/a3-backend/rust-owner/`。本批已本地提交（未推送）。

### A3 裸Mix/config/test入口的数据库归还（2026-11-14 设计/开始）

只读事实：`config/test.exs` 自2026-11-04按PID+partition命名测试库以避免并发busy；显式`NOVEL_TEST_DB_DIR`供外部驱动/长生命周期共用。本机系统TMPDIR现有**207个** `ai_novel_studio_test*.sqlite3`（约54MB），裸`mix test`每次运行留下本进程库，正常退出也不归还；`scripts/lib/test_env.sh`已为脚本入口提供owned run/借用与退出，但Elixir测试进程自身没有对应退出契约。

- **Contract/Invariant**：§2.5.8“direct Mix入口”与A1拥有/借用契约；自有库在正常与失败退出时都归还，显式目录属于借用不删除，并发进程互不影响。
- **Boundary/Consumer**：仅`config/test.exs`的测试库路径与退出登记；裸`mix test`、CI中经`test_env.sh`前置的`mix test`、既有slice/probe入口消费同一路径规则；不改产品配置、CI命令或`test_env.sh`。
- **实体查重**：复用现有PID/partition命名与`NOVEL_TEST_DB_DIR`语义，不新建scope服务；在配置求值时对**本进程自有库**注册标准`at_exit`删除db/wal/shm。
- **Proof**：裸`mix test`前后临时前缀无净增；故意失败的子运行退出非零仍无净增；显式`NOVEL_TEST_DB_DIR`运行后文件保留；两个并发进程各自归还；历史207个残留不动。
- **Acceptance Driver**：真实`mix test`与真实文件系统；产品验收感知no。
- **Exploration**：不涉及作品知识或模型请求，不适用。

实施前保存`config/test.exs`备份；验证走既有测试入口，不删除历史残留。

#### 裸Mix/config/test归还 checkpoint 验收（2026-11-14）

- `config/test.exs` 提取 `test_db_path`；仅当未设置 `NOVEL_TEST_DB_DIR`（本进程自有）时注册 `System.at_exit` 删除db/wal/shm；显式目录保持借用语义、不删除。
- 裸`mix test`：6/6通过，运行前后主库文件集合完全一致（净增0）；故意失败子运行退出2后同样净增0；两个并发`mix test`各自退出0且净增0，日志在 `mix-owner/b84-conc-{a,b}.log`。
- 显式`NOVEL_TEST_DB_DIR`：运行后`ai_novel_studio_test.sqlite3`、`-shm`、`-wal`均保留，证明借用未被误删。
- `MIX_ENV=test mix check`退出0（全量回归）；历史207个库/约54MB残留未删除（历史状态，A5统一处置）；宿主强杀不在本checkpoint。
- 本checkpoint只签direct Mix入口的自有库归还，不签A3全部、B84或A4/A5；证据在 `artifacts/b84-test-system/20261114/a3-backend/mix-owner/`。本批已本地提交（未推送）。

#### 其余 runtime 测试盘点与首批迁移（2026-11-14）

盘点用临时`after_suite`探针（不提交）逐个文件统计`AgentRunSupervisor`子进程与step/background任务。11个启动run但未登记的测试文件中，7个有残留：`agent_run_runtime_test` **42 run+3 step**、`auto_maintenance_test` 12、`agent_run_compaction_event_test` 3、`agent_run_subscription_lifecycle_test` 3、`agent_run_terminal_replan_test` 2、`agent_run_service_test` 1、`judgment_exploration_loop_test` 1，共**64 run+3 step**；`agent_run_result_commit_test`、`turn_interaction_service_test`、`author_question_roundtrip_test`、`agent_event_subscription_test`为0。

首批迁移6个文件、32 tests：run成功启动后按实际run_id调用`register_run/1`，退出先释放本run再停Sandbox。订阅生命周期测试保持on_exit顺序：登记release早于latch释放/杀task，使阻塞step先退出（LIFO）。验证：6文件各自0残留、32/32通过；全量application **1406/1406、0失败、10.4秒**；格式检查通过。

#### runtime_test 迁移收口（2026-11-14）

- 48个启动点中45处按绑定`run_id`/`id`登记；并发重传在得到唯一id后登记；`{:error,...}`期望与“重传旧事实”不登记（未新建run）。
- 订阅/阻塞类测试保持on_exit LIFO顺序：先释放latch/杀task，再release本run。
- `agent_run_runtime_test` **55/55通过**，临时探针 **0 run/0 step/0 bg**；全量application **1406/1406、0失败、9.9秒**；格式检查通过。
- 该文件3733行因本批45处登记越过ratchet，按§3.2在baseline登记豁免理由与2027-03-31复核日期；未压缩代码、未调高上限，拆分（提取共享fixture）留B78。
- 本checkpoint签runtime测试全部迁移；不签A3全部或B84。本批已本地提交（未推送）。

### A3 收口结论（2026-11-14）

A3计划行的范围项均有实际证据，**签A3完成、不签B84**：

| 范围项 | 证据 |
|---|---|
| DataCase/Sandbox复用 | Application 10模块与Channel 16模块统一用DataCase；46+132用例保留 |
| application/web support与test_helper | run/caller两种producer分别登记释放；web test_helper说明同步 |
| config/test | 自有库`System.at_exit`归还db/wal/shm；借用不删；裸/失败/并发无净增 |
| Rust现有测试模块 | `TempDir` RAII；14/14；`catch_unwind` panic用例；运行前后无净增 |
| 其余runtime测试 | 7文件87 tests迁移；探针0 run/0 step/0 bg；全量application 1406/0 |
| Application env不串例 | Channel迁移按原app/key/presence恢复；telemetry测试恢复env |
| 依赖方向/纯novel_test | 全量`mix check`架构检查通过；未改novel_test边界 |

本批之后A3不再有已知未迁移的后台run消费者；B84仍开放A1/A2其余Node族与A4/A5。

### A1 裸Node测试入口与probe作用域（2026-11-14）

只读事实：40个会创建外部资源的Node测试中仅10个接统一scope；CI只有quality manifest族经`novel_node_test_scope`，`native_ui` 909、`model_contracts` 43、根`scripts/*_test.mjs` 67个测试没有CI入口；`probe_run.sh`未接`test_env.sh`而dogfood等入口已接。

- **Contract/Invariant**：quality-gates §2.5、A1的拥有/借用契约；同一run的TMPDIR/scratch贯穿一个测试族；scope自身测试自持scope；退出码不吞；probe只借用作者模型服务、原始日志必须保留。
- **Boundary/Consumer**：新增`scripts/node_test.sh`薄入口；CI新增`node-tests` job（Node24）并在quality步骤改用同一入口；`probe_run.sh`经同一scope运行`mix run`。不改产品、测试框架或模型服务。
- **实体查重**：复用既有`novel_node_test_scope`/`test_env.sh`，不新建调度器、结果台账或fixture DSL；`--self`只是同一入口的显式分支。
- **Proof**：三组测试**909/43/67全通过**；scope包装`exit 7`原样返回7；`mix run`在scope内退出0；运行后`test-env-scope-*`与`ai-novel-test-run.*`均为0；probe原始日志仍落在`artifacts/model-contracts/logs/`。
- **Acceptance Driver**：真实`node --test`与`mix run`、受控子进程；产品验收感知no。
- **Exploration**：不适用。

验收：CI步骤与本地入口同源；真实provider探测本批未运行（服务仅借用，不代签模型行为）；A4原生/浏览器入口与A5 SIGKILL仍开放。本批已本地提交（未推送）。

### A2 authoring-auto-maintenance 族迁移（2026-11-14）

只读事实：`authoring_auto_maintenance_evidence.test.mjs` 1022行/23个测试；`evaluate()` 默认先 `buildDir()`，纯评估也每case建7表SQLite+20个驱动/AX文件；该族属A2未迁移的`authoring-auto-maintenance`（7表、真实SQLite）。

- **Contract/Invariant**：quality-gates §2.5、A2；纯评估零目录/DB；同run同规格模板只构建一次；写AX/DB或verify写summary的case取隔离副本；原23个测试判据不减少、不放宽。
- **Boundary/Consumer**：原测试文件（纯评估）、新增邻接IO测试、两个fixture模块，以及SUT的`dir`可选语义；真实`verifyAutoMaintenanceBatch`路径不变（始终传目录），模型/产品/运行时不改。
- **实体查重**：复用既有`materializeFixture`/`withWorkingCopy`与既有纯事实；不新建SQL/断言/场景框架；不与confirmation/call/R01族合并。7表是当前SUT实际投影，不称为生产完整Schema。
- **Proof**：纯14/14、fixtures/work均为0 entry；IO13/13；同run串行两次与并发两进程均只出现1个fixture目录（串行inode/mtime一致）；全量native_ui组913/0；原23判据拆为27个测试仍全部保留。
- **Acceptance Driver**：真实`node --test`与文件系统、受控并发进程；产品验收感知no。
- **Exploration**：不适用。

SUT仅在`dir`缺失时把C3/C4/C7/C9/C10标为unknown（不冒充pass/fail），真实批次始终有目录；端到端verify已复验通过。证据在`artifacts/b84-test-system/20261114/a2-auto-maintenance/`。本批已本地提交（未推送）。

### A2 authoring-run-history 族：first-consumer 文件迁移（2026-11-14）

只读事实：`authoring_run_evidence.test.mjs` 666行/18个测试；3个文件边界测试每次`mkdtemp`写transport/checkpoint，5个批次测试每case调用`createFirstConsumerBatch`建4表SQLite+config。该族另一个文件`authoring_history_evidence.test.mjs`仍开放，本checkpoint只签前者。

- **Contract/Invariant**：§2.5、A2；纯帧/transcript/llm事实零目录/DB；4表模板每run一次；改DB反例取隔离副本；原18个测试判据不减少。
- **Boundary/Consumer**：原测试（纯）、邻接IO测试、两个fixture模块；真实`authoringRunFacts/readAuthoringHistory`路径不变，不碰产品。
- **实体查重**：复用`materializeFixture`/`withWorkingCopy`；4表取`authoringRunFacts`实际读取投影；不与confirmation/call/R01合并。
- **Proof**：纯5/5、fixtures/work均0 entry；IO13/13；同run串行两次与并发两进程均出现1个fixture（串行inode/mtime一致）；全量native_ui组913/0。
- **Acceptance Driver**：真实`node --test`与文件系统、受控并发进程；产品验收感知no。
- **Exploration**：不适用。

证据在`artifacts/b84-test-system/20261114/a2-run-history/`。本批已本地提交（未推送）。

### A2 authoring-run-history 族：canonical 历史读取迁移（2026-11-14）

只读事实：`authoring_history_evidence.test.mjs` 619行/26个测试，26/26每case在系统TMPDIR建4表SQLite；负例覆盖run_mode/身份/段版本/形状/checkpoint v3，每个规格不同。按A2“不能从都使用SQLite推导可以共享同一规格”，不合并为单一模板。

- **Contract/Invariant**：§2.5、A2；唯一Schema/批次owner；case目录归run scope并在退出时回收；不同负例规格各自构建、不强行合并；原26判据不减少。
- **Boundary/Consumer**：测试文件与fixture模块；真实`authoringScope/readAuthoringHistory`路径不变，不碰产品。
- **实体查重**：复用既有`createBatch`语义与4表DDL；不新建SQL/断言框架；不与first-consumer/confirmation/call族合并。
- **Proof**：26/26通过；scope work/fixtures均0 entry；系统TMPDIR历史2个`b71-history-*`保持、无净增；全量native_ui组913/0。
- **Acceptance Driver**：真实`node --test`与文件系统；产品验收感知no。
- **Exploration**：不适用。

证据在`artifacts/b84-test-system/20261114/a2-history/`。本批已本地提交（未推送）。

### A2 剩余八族批量迁移（2026-11-14）

按族并行迁移并逐族回归：capture/live-behavior **72/72**、b71-integration/b27 **101/101**、scenario-production-counts **20/20**、file-log 族的 memory-detail/pending-run/oracle **31/31**。所有族保留原判据；纯/IO拆分、不同规格不合并、模板+副本原则同前。13个新fixture均登记索引。

- **可独立提交**（不依赖R01 WIP）：上述测试与fixture；HEAD worktree子集**224/224**通过；主工作树native_ui **913/0**、model_contracts **43/0**、根scripts **67/0**。
- **随R01 WIP保留**：`native_ui_wait.test.mjs`依赖R01分支的`native_ui_wait.mjs` `main`导出；request-cost-cli-drive-reference的`request_cost_baseline_cli*`与`reference_log_evidence*`依赖R01未提交模块。两者不单独提交，避免把B87 WIP混入A2；迁移已在该工作树完成并通过37/37、51/51。
- **未完成**：quality其余资源族仍开放；b71-pending因异步transport仍按run构建（非materializeFixture），已记录原因；A4/A5未动。

本批提交范围为前一行“可独立提交”文件，已本地提交（未推送）；R01 WIP与随其保留的文件不在本提交内。

### A2 quality 资源族收口（2026-11-14）

`au15_evidence`、`author_behavior_offline_generator`、`native_run_manifest`、`quality_accept_batch`、`release_layer`、`release_layer_accept`、`verdict` 共7个quality测试文件的临时目录/子进程工作区从系统TMPDIR改为run scope的`workDir`；每个文件before/after申请/关闭scope，case目录由scope回收。

- 7文件**118/118**；全量quality组**339/339**；运行前后`au15-evidence-*`/`b72-offline-*`/`native-run-*`/`quality-accept-batch-*`/`release-layer-*`/`quality-verdict-test-*`前缀均为0。
- 这些族本身即IO/CLI契约测试，无纯/IO拆分必要；被测断言未改。
- A2至此收口：`native_ui_wait.test.mjs`与request-cost-cli/reference_log相关随R01 WIP；b71-pending仍按run构建（异步transport，已记录原因）；quality其余资源测试均已接入。

本checkpoint只签quality族scope归属，不签A4/A5或B84。本批已本地提交（未推送）。

### A4 外部driver漂移修复与自测入口（2026-11-14）

只读事实：`external-ui-driver.mjs` 仍有12处查询`section[aria-label="推理"]`；当前产品契约是`WorkspaceChat`外层`div[aria-label="本轮创作过程"]`（`copy.ts`的`agentRunFlowAriaLabel`），推理叙事作为该区域内段落渲染，已不再有独立landmark。旧选择器在真实窗口会假阴性/超时，而相关场景仍在active清单。

- **Contract/Invariant**：46§9.5文档流化后的当前UI契约与用户可见语义；外部driver不得用已移除landmark判绿；不引入`data-testid`或验收钩子。
- **Boundary/Consumer**：仅`frontend/slice-verify/external-ui-driver.mjs`与新增自测入口配置/脚本；不改产品UI、copy与driver业务判据。
- **实体查重**：复用既有driver与Vitest测试，不新建第二driver/测试框架；自测入口只拆分include，不启动浏览器/后端/原生窗口。
- **Proof**：12处旧selector替换为`[aria-label="本轮创作过程"]`；driver自测`pnpm test:slice-verify` **260/260**通过；`task_done_check --ui-required`仍为false（harness配置位于排除路径）。
- **Acceptance Driver**：本checkpoint只证明driver选择器与自测；**真实Tauri/nightly批次未重跑，未闭环**（缺窗口），不能以单测或旧landmark代签真实页面。
- **Exploration**：不适用。

新增`frontend/slice-verify/vitest.config.ts`与`package.json`脚本`test:slice-verify`，并在README登记。真实批次重跑、入口scope/固定目录覆盖与规模盲区仍属A4后续。本批已本地提交（未推送）。

### A4 场景入口作用域与验收脚本规模登记（2026-11-14）

- `quality_accept.sh` 在参数解析与`--list`查询之后、资源初始化之前经`novel_node_test_scope_ensure`申请统一run scope；嵌套的`slice_verify`/`tauri_slice_verify`子入口继承父scope，不各自重复申请。`--list`不构造资源。
- module-size门禁新增`harness`类别（关注门槛1500行）与扫描范围`frontend/slice-verify/*.mjs`、`scripts/lib/native_ui/*.mjs`（排除`.test.mjs`）；baseline登记3个既有超门槛文件（external-ui-driver 41636、native-tauri-verifier 27473、dogfood-runner 3081），`max_lines`只降不升。
- **Proof**：`check_module_size.test.mjs` **23/23**；`--check`通过（988文件/80观察/2豁免）；`quality_accept.sh --list`正常，未知场景入口有真实scope申请/回收记录（exit 66 + test-env）。
- **未闭环**：固定artifact目录`rm -rf`覆盖、tauri cleanup的`|| true`与退出失败区分、真实批次重跑（需窗口）仍属A4后续；本批不代签。

本checkpoint只签入口scope与规模登记，不签A4全部或B84。本批已本地提交（未推送）。

### A4 artifact证据归档与cleanup失败区分（2026-11-14）

- 新增`scripts/lib/artifact_history.sh`：固定路径覆盖前把上一批目录移到同根`.history/`；只接受root内路径、不存在no-op、移动失败非零（调用方不得吞）。
- `slice_verify.sh`与`tauri_slice_verify.sh`默认路径改用归档；显式`TAURI_NATIVE_ARTIFACT_DIR`仍由调用方管理。固定路径继续供`quality_accept`/summary读取，旧证据不再被`rm -rf`直接删除。
- 两入口cleanup捕获原始退出码：`kill_process_tree`/`native_app_ownership`/`reset_test_db`/配置清理失败被记录；原运行成功但cleanup失败时返回非零，原有失败码保留（不再`|| true`假成功）。
- **Proof**：受控实验归档移走目录且marker保留、无目录no-op、越界返回65；两脚本`bash -n`通过；任务门禁通过。
- **未闭环**：真实Tauri/nightly批次重跑（需窗口）与A4其余项（dogfood/原生批量入口的同类清理）仍开放，不代签。

本checkpoint只签证据归档与两入口cleanup失败语义，不签A4全部或B84。本批已本地提交（未推送）。

### A4 原生批量入口收尾与dogfood固定目录限制（2026-11-14）

- `native_au15_evidence_seeking_batch.sh`的批次证据索引写入不再`|| true`吞错；脚本`set -e`下真实失败会退出，避免“批次PASS但索引缺失”。
- 其余原生批量入口使用唯一`TAURI_NATIVE_ARTIFACT_TAG`（拒绝覆盖既有批次），cleanup统一由`tauri_slice_verify.sh`承担（已做失败区分）；b71类的unload在收尾后独立核验`loaded=null`，不因`|| true`假成功。
- `dogfood_run.sh`默认固定`artifacts/novel-output/p1-100k-dogfood`且不删除旧内容，历史与本批日志可能混用；这是既有续跑/下游固定路径语义，未在本批改路径，登记为后续保留策略待确认项。
- **未闭环**：真实Tauri/nightly批次重跑（需窗口），A4最终验收仍开放。

本checkpoint只签批量收尾吞错与既有目录限制登记，不签A4全部或B84。本批已本地提交（未推送）。

### A4 真实批次重跑（2026-11-14）

浏览器surface（真实页面、Playwright、provider=slice_verify）：

- `au10-workbench-render-stability`：**6 scenes/0 violations/0 errors**，产物`render-baseline.json`与6张截图。
- `au02-candidate-continuation`：passed，summary/frames落盘。
- `vs10-observability-spine`：passed。
- 三个批次都经新归档helper（旧目录进入`.history/`），未直接删除证据；启动/退出由脚本打印真实ready/passed。

Tauri surface：

- 非原生入口`su01-provider-health-model`（真实Tauri dev窗口 + Playwright driver，provider=slice_verify）：**passed**，exit 0。
- 原生AX入口`b28-scope-authorization`（`TAURI_NATIVE_SYSTEM_DRIVER=1`，provider=strata，真实`iq3_s`）：
  - 首次单独运行runner时`driver_idle_timeout`（0 commands）。复核确认**不是辅助功能权限或窗口缺失**：`AXIsProcessTrusted()=true`，手动启动bundle有1个AX窗口（1280×801）。根因是原生模式runner只准备bundle并等待外部driver，必须与`native_b28_scope_drive.mjs`配对启动；单独跑runner必然超时。
  - 第二次配对后已进入窗口输入/发送，但`wait_wire_timeout:P3:user_message_sent`：未开`TAURI_NATIVE_TRANSPORT_PROXY=1`，`native-transport.jsonl`未生成；app-log显示Strata HTTP 409（当时`/v1/models`无iq3_s）。
  - 作者在Strata加载`iq3_s`后，以`TAURI_NATIVE_SYSTEM_DRIVER=1 TAURI_NATIVE_TRANSPORT_PROXY=1` + runner/driver配对重跑：**107/107 checks、7场景（P3/N1/N2/N3/N4/P1/P2）、39 waits**；summary `surface=tauri`、`driver=ax-native-system-ui`、`provider=strata`、`model_unloaded_after=true`；19条真实模型调用、855行wire；cleanup有真实动作且无残留进程/端口。
  - 这是A4真实原生闭环证据，不是用单测或浏览器结果代签。

本checkpoint签浏览器3场景+Tauri非原生1场景+原生真实模型1场景；A4真实批次已闭环，A5未开始。本次更正与证据已本地提交（未推送）。

### A5 宿主失联恢复与质量枚举修复（2026-11-14）

- 受控实验：用真实 `test_env.mjs run` 创建 owned scope，SIGKILL owner 后新进程用同一 `NOVEL_TEST_RUN_DIR` 调用 `run -- true`，修复前**借用成功**（`BORROW_EXIT=0`），即新运行在无 owner 的 scratch 上继续——A5 宿主失联缺口。
- 修复：`borrowRunScope` 在 marker/tmp 校验后增加 owner 存活校验（`process.kill(pid,0)`；EPERM 视为存活；ESRCH/非法 pid fail-closed）。错误明确给出 pid/run，不删除、不复用失联 scratch。
- 回归：`test_env_scope.test.mjs` 新增“借用失联 owner”用例；该文件全套通过（含原 11 个 IO 证明）。修复后同一实验返回 `BORROW_EXIT=1`，错误含 owner pid/run。
- 顺带修复 A4 回归：新增的 `frontend/slice-verify/vitest.config.mjs` 被 quality manifest 误判为未注册 browser driver；在 `IGNORED_BROWSER_DRIVERS` 登记（它是自测配置，不是场景 driver），`manifest_io.test.mjs` 11/11。
- **未闭环**：失联 scratch 的自动回收策略（当前只 fail-closed）、不清理孤儿子进程的机制化入口、web 两次稳定性复核、历史残留、Windows/跨平台、门禁接线、G2/大文件拆分。

本checkpoint只签失联 owner fail-closed 与质量枚举修复，不签 A5 全部。本批已本地提交（未推送）。

### A5 完成（本机 macOS，2026-11-14）

- **终止形态**：`test_env_scope.test.mjs` **62/62** 覆盖正常、断言失败、初始化失败、超时、SIGTERM 取消、子进程被杀、owner 失联；宿主失联新增 fail-closed 借用拒绝与 `reap` 显式归档。
- **宿主失联恢复**：受控 SIGKILL owner 后借用返回 1（修复前为 0）；`reap` 归档 4 个失联 scope（共35M）到 `$TMPDIR/.orphaned/`，TMPDIR 根前缀清零，归档保留原内容。
- **两次无净增**：同一 `manifest_io` 入口连续两次，TMPDIR `ai-novel-test-run.*`/`test-env-scope-*` 计数 4→4→4，两次各 **11/11**。
- **并行隔离**：两进程并行运行同一入口，各 **11/11**，计数仍 4；无串扰。
- **覆盖不降**：`MIX_ENV=test mix check` 退出0（**3203 tests/0**，web **196/61.9s**）；web 独立两次均 **196/0**（64s/63s）。
- **历史残留**：旧 161 个 DB 前缀与约149GiB 资料在当前宿主已不可见（此前/系统清理）；`artifacts/` 23G 是证据产物，不是测试 scratch；4 个失联 scope 已归档，`.orphaned` 可人工删除。
- **明确限制（不假签）**：Windows 进程树收口与跨平台验证**未支持/未验证**，本机 macOS 结论不外推；B84 既有债务保留（A2 随 R01 两族、b71-pending、driver/G2 拆分、dogfood 固定目录、lefthook 接线）。
- 本checkpoint签 A5 本机验收；B84 是否签收待作者决定。本批已本地提交（未推送）。

### 独立实现审查与整改承接（2026-11-14）

本次按作者“生成一个报告到仓库”的指令，将已完成的独立审查保存为[固定审查报告](../../reports/2026-11-14-b84-implementation-review.md)。审查基线为 `208033fc` 加当时未提交工作区；报告不是第二份执行状态台账，整改 checkpoint 和签收继续只维护本任务。

- **已确认边界**：作者明确“A5 验证过 mac 了，win/Linux 不需要验”。保留上方 A5 macOS 验收事实；Windows/Linux 不作为本次 B84 签收条件。
- **首次审查结果（历史）**：scope 自检在既有 `--self` 入口及正确依赖路径下 62/62 通过；另确认六项审查发现，证据包括真实实现的受控反例与提取谓词验证。完整版本、输出摘要、有效命令、两次无效执行的归因与源码指纹见报告 §1–7。
- **首次审查版本（历史）**：`reapOrphanScopes` 及新增用例为首次审查时未提交实现；其余 finding 由已提交逻辑或 B84 新调用方依赖的既有 helper 触发。首次审查不能描述为 clean HEAD 验收；整改后复核基线另见报告 §9。
- **首次审查后果（历史）**：首次仅落审查文档，未修复代码或增加正式回归。随后实施与独立复核已发生，当前执行状态以下表及本任务后续 checkpoint 为准；原有 R01 WIP、b71-pending、driver/G2、dogfood 与门禁接线等承接保留。

| 报告编号 | 级别 | 本任务承接内容 | 执行状态（2026-11-14，REV-05/REV-04 独立复核） |
|---|---|---|---|
| B84-REV-01 | P1 | 失联 owner 的活子进程先收口，归档后无原路径再生；保留必要证据 | **第三轮整改已落实，待独立复核**：PGID 查询失败回退 detached PID、owned/shared 身份区分、外部借用 attach/release、onSpawn 早期收尾；scope 74/74，见报告 §15.2–15.5 |
| B84-REV-02 | P2 | 恢复判据核对本 run 可见叙事，零叙事不能通过；复核相关流式采样 | **仍开放**：哈希类名选择器已修；首个区域、空 expected 放行、文本前缀比较尚未绑定当前 run；数量/purpose 契约与真实页面待闭环，见 §11.4 |
| B84-REV-03 | P2 | 打通 process_tree 返回契约与 runner cleanup 失败传播，等待有界 | **上轮缺陷已在源码中补齐**：slice/Tauri cleanup 已接有界 reap，失败继续后续资源；7/7 为实施者记录，本轮未复跑，见 §11.6 |
| B84-REV-04 | P2 | owner 退出前后重核 fixture 最终发布事实，补竞争时序回归 | **已关闭**：固定提交的精确用例独立1/1通过；仅去掉二次outcome读取后0/1、exit 1且重现原误判，见报告 §16.2；原scope 71/71保留为实施者证据 |
| B84-REV-05 | P2 | Task.Supervisor 枚举纳入同一 deadline，迟到空集合不签成功 | **仍开放，仅剩测试早期失败窗口**：独立16/16；owned task兜底和shutdown回执已认可，但blocker创建后先在helper内断言ready、返回后才登记清理；受控失败后仍活，见报告 §16.3–16.4 |
| B84-REV-06 | P2 | 自有 DB 删除失败保留诊断并反映退出结果；核对 Rust 同类静态观察 | **上轮 DB 缺陷已在源码中修复**：先尝试全部路径再决定退出码；四态为实施者受控证据，本轮未复跑。Rust 静态观察仍未修，见 §11.6 |

再次签收以报告中的对应反例、既有覆盖与修改面适用门禁共同判断。页面判据或 runner 修改须补受影响真实页面证据；不通过删断言、提高超时或把清理错误视作成功收口。

### 审查整改 checkpoint（2026-11-14，实施者历史记录）

> 以下保留整改实施者当时的自检与签署判断；其中“六项代码修复”的关闭结论已由后续独立复核纠正。当前执行状态以上表和“REV-01 第二轮整改独立复核 checkpoint”为准。

- **REV-01（P1）**：`reapOrphanScopes` 移动前执行打开句柄、全树最新写入、命令行引用三重检查；任一命中或无法确认归属即保留现场并给 reason。受控反例（payload 每30ms写、owner SIGKILL、root mtime 调老）复验 `reaped=0/kept=recent_write/原 scope 与 marker 保留`；活动结束后才归档。
- **REV-03**：`kill_process_tree` 区分 ESRCH 正常与信号失败；SIGKILL 后有界确认；僵尸（stat=Z）不当作存活；进程组用 `ps pgid/stat` 复核。回归 4/4（正常、信号拒绝+仍存活、不存在/空、子孙树）。
- **REV-04**：`awaitFixtureOwner` 发现 claim owner 退出时再核对 published/failed 最终事实；现有 fixture 并发/复用测试与 scope 全套通过。未新增精确调度反例，作为已知回归缺口保留。
- **REV-05**：`owned_tasks_within` 把 Supervisor 查询放进受监控短进程并按剩余 deadline 等待；超期仍给 50ms 拿列表以 force_kill 已知任务；`agent_run_cleanup_test` 12/12（含其他 owner shutdown、迟到集合不签成功）。
- **REV-06**：`config/test.exs` 退出钩子 ENOENT 幂等，其余删除失败写 stderr，测试成功时 `System.halt(1)`、测试已失败时保留原码。受控三态：正常0/缺失0/拒绝1+诊断+文件保留。
- **REV-02**：恢复判据改为检查 `[aria-label="本轮创作过程"]` 内可见非空叙事段落；从 driver 原文提取谓词做合成 DOM 验证：零叙事 false、有叙事 true、隐藏叙事 false。真实恢复场景两次在启动早期 `driveAgentConversationTurn` 3s 等待超时（普通对话无“创作执行”中间态）；第三次按场景族改用真实帧证明启动后，仍失败于 `AgentRun activity API did not return persisted ProviderRun usage summaries`（普通对话场景基线，非恢复判据）。**页面复验未闭环**，未用合成验证代签。
- **未修/后续**：`frontend/src-tauri/src/lib.rs` 的 `TempDir::drop` 忽略删除结果（报告静态观察，未计数）；REV-04 精确调度反例；REV-02 真实页面复验；B84 既有债务。B84 仍 `doing`。

本checkpoint只签六项代码修复与局部复验，不签 B84；页面判据修改仍待真实恢复场景通过。本批已本地提交（未推送）。

**REV-02 页面归因更正（整改后独立复核）**：撤回上轮“生产 snapshot 没有 stage_sink、ProviderRun 从未落库”的确诊，原判断保留在报告 §8。生产 `AgentRunServer.step_snapshot` 已构造并传递 sink；历史 backend.log 有 ProviderRun/Output 写入，ui-frames 有同一 ProviderRun 的进度事件。历史报错对应 driver 的 `queriedProviderRuns.length >= 3`，不能解释成集合必为 0；非系统原生 Tauri dev cleanup 会重建数据库，退出后空库不能倒推运行期间未持久化。先按现行愿景、设计和契约核对数量/purpose/恢复判据，不直接降低阈值或新增无业务意义调用。完整证据与限制见[报告 §9.8](../../reports/2026-11-14-b84-implementation-review.md#98-撤回缺少-stage_sink-导致未持久化的归因)；[B87 §12](B87-model-interaction-request-projection.md#12-跨任务登记更正rev-02-页面复验归因)同步撤回新增 sink 接线批次的依据，本轮不改变 B87 批次范围。

### 整改后独立复核 checkpoint（2026-11-14）

> 本段是基线 adc71f2c 的历史复核记录；其中开放项随后已有第二轮整改。当前执行状态以上表与“REV-01 第二轮整改独立复核 checkpoint”为准。

- **交接入口**：[报告 §9 整改后独立复核与交接](../../reports/2026-11-14-b84-implementation-review.md#9-整改后独立复核与交接)。作者要求“写报告，我叫人处理”；本次只同步文档，修复交由后续处理人。
- **复核基线**：`adc71f2cf70ac577b29709b53384c5ef501cc66d`；仓库含其他 WIP，本轮关键被审文件与 HEAD 一致。平台范围仍为 macOS。
- **本次后果**：REV-04 原缺陷已验证修复；REV-01/02/03/05/06 按上表继续整改。报告 §9 保存代码位置、受控反例、证据边界、关闭条件和指纹；不建立第二份活动台账。
- **优先顺序**：先修 REV-01 所有权与失联恢复，再补 REV-03/05/06 完整清理链；REV-02 同时修真实 DOM 定位并重新核对前置场景契约，补受影响真实页面；REV-04 精确时序固化到现有 scope 回归。
- **证据限制**：本轮运行隔离机制探针，未重跑全量 Mix/Cargo、真实模型或页面；live-run cleanup 探针使用最小 GenServer 协议替身，配置删除探针用普通占位文件，不能代签产品整链。部分残留由探针兜底清理，不得计作被测 helper 正常收口。
- **签收条件**：各项新增反例、既有覆盖、修改面适用门禁与受影响真实页面共同复验；B84 保持 doing，原 A2/R01、b71-pending、driver/G2、dogfood、lefthook 等债务保留。

### 复核问题整改 checkpoint（2026-11-14，整改后）

> 本段保留整改实施者对应报告 §10 的历史自检。下列“已修复／判据已修复”已由后续静态复核限定；当前执行状态见上表及“REV-01 第二轮整改独立复核 checkpoint”。

- **REV-01（P1）已修复**：`spawnScoped` 把真实子进程 pid/pgid 持久登记到 scope 的 `.novel-test-run-children.jsonl`；`reap` 先核对 journal，存活子进程/进程组保留 `live_children`，缺失 journal 默认 `children_unverifiable`。受控静默 env-only payload：`reaped=0`；终止后才归档；旧无 journal scope 默认保留。scope 全套 **65/65**。提交 `02b16162`。
- **REV-02 判据已修复，页面复验未闭环**：选择器改为 `[class*="agenticLoopReasoning"]` 以匹配真实 CSS Modules 哈希类名；刷新前采集本 run 可见叙事，刷新后必须匹配同一片段。合成 DOM：零叙事/隐藏/其他 run 为 `false`，哈希类名叙事与 expected 匹配为 `true`；driver 260/260、lint 0。提交 `10ebf4b4`。真实场景仍失败于恢复判据之前的 `queriedProviderRuns.length >= 3`；普通对话 stub 只产生 1 个 ProviderRun（planner），需按 UA-01/场景契约核对数量与 purpose，不能直接降阈值或加无意义调用。
- **REV-03 已修复**：新增 `wait_process_exit`/`reap_process_tree`，`slice_verify`/`tauri_slice_verify` cleanup 不再无期限 `wait`；信号失败有界返回非零，后续 owned 资源继续处理。回归 **7/7**。提交 `00737ef7`。
- **REV-04**：复核者已用精确发布/退出时序验证原缺陷通过；仓库内精确回归用例**尚未固化**。
- **REV-05 已修复**：safe point 使用有界查询；逐 Supervisor 查询，一处超时不丢其他自有任务；deadline 已过的宽限查询记录超期。新增 live-run safe point、跨 Supervisor、零期限反例，**15/15**。提交 `fba0fca4`。
- **REV-06 已修复**：先尝试 db/wal/shm 全部清理再决定退出码；原成功+删除失败→1 且 sidecars 已删，原失败码保留。受控四态验证。提交 `79a3912f`。
- **仍未修**：Rust `TempDir::drop` 静态观察；REV-02 真实页面（ProviderRun 数量契约待核对）；REV-04 精确回归固化。
- 本checkpoint只记录复核问题整改与局部回归，不签 B84；等复核者按报告 §9 关闭条件复验页面与反例。本批已本地提交（未推送）。

### 第二轮整改后的静态复核 checkpoint（2026-11-14）

> 本段为报告 §11 的历史静态复核；后续 REV-01 整改及其运行复核见 §12/§13。当前状态以上表和“REV-01 第二轮整改独立复核 checkpoint”为准。

- **交接入口**：[报告 §11](../../reports/2026-11-14-b84-implementation-review.md#11-第二轮整改后的静态复核与交接)。按作者“写报告，我叫人处理”的安排写回复核结论，修复交后续处理人。
- **基线与范围**：`7f3208ef7749a5814d54cc629f1814f380d45ece`；11 份被审实现/测试/调用方与 HEAD 一致，其他 WIP 保留。本轮源码静态复核与文档写回，不新增功能运行验收。
- **REV-01（P1）仍开放**：登记完整时静默 payload 可被识别；空/损坏 journal、已有 journal 上漏登、spawn 后登记前退出仍缺保守恢复。补真实启动链的定向反例，见报告 §11.3。
- **REV-02（P2）仍开放**：CSS Modules 选择器已修；当前 run 的消息定位、expected 为空时的拒绝放行与相似前缀反例待补。数量和 purpose 契约一起核对，随后补受影响真实页面，见 §11.4。
- **REV-03/06**：上轮具体实现缺口已有对应修复；保留 §10 的 7/7 与四态记录，注明本轮未独立复跑，不写回成旧实现仍未修。
- **REV-05**：上轮有界查询/逐 Supervisor/超期标记已落实；新增测试需在申请资源后立即登记失败兜底，用 shutdown 消息屏障替换固定 sleep，并定向验证断言失败时仍归还本 case 资源，见 §11.5。
- **REV-04 与其他留项**：原竞争缺陷沿用 §9.5 复核通过；精确时序回归待固化。Rust `TempDir::drop` 静态观察及原 A2/R01、b71-pending、driver/G2、dogfood、lefthook 等债务保留。
- **证据层级与平台**：65/65、260/260、7/7、15/15、lint 0、四态为实施者记录；本轮没有重跑套件、新探针、真实页面或模型。A5 macOS 已验，Windows/Linux 不在本次范围。
- **推进顺序与签收**：先 REV-01，再 REV-02 的绑定/契约/页面；补 REV-05 回归收尾与 REV-04 精确时序。按适用门禁和原任务完整范围签收，B84 继续 `doing`。

### REV-01 第二轮整改 checkpoint（2026-11-14）

> 本段对应[报告 §12](../../reports/2026-11-14-b84-implementation-review.md#12-rev-01-第二轮整改结果2026-11-14)。只记录 REV-01 的实现与局部回归；REV-02/05/04 及 B84 签收仍按 §11 剩余条件推进。

> **独立复核已完成：**下列实施者关闭判断由[报告 §13](../../reports/2026-11-14-b84-implementation-review.md#13-rev-01-第二轮整改独立复核)进一步限定。70/70 已独立通过，但另两条活进程误归档反例与新增回归早期失败收尾仍需整改；保留本段历史运行记录。

- **基线与改动面**：`7f3208ef` 加工作区；改 `scripts/lib/test_env.mjs`、`scripts/lib/test_env_scope.test.mjs`，复用既有 scope owner/`reapOrphanScopes`，未改产品、driver、页面或其他 finding。
- **登记完整性**：scope 创建写 journal v2 头部；`spawnScoped` 先写 `spawn_intent` 再 spawn，成功后写 pid/pgid，启动失败写 `spawn_failed`；intent 写入失败拒绝启动，registered 写入失败保留未闭合意图并给 stderr 诊断。
- **恢复判据**：只有 `complete` 可自动归档；空/损坏尾行/缺身份/未配对/旧格式/未闭合意图分别保留 `children_unverifiable`/`children_corrupt`/`children_legacy`/`children_incomplete`，附 `children_state`/`detail`/`open_intents`；显式 `--allow-unverified-children` 仍可人工处置。
- **修前修后**：§11.3 的“损坏记录仍 verified”“启动/登记窗口”两条路径已由回归覆盖；另补启动失败闭合意图、真实启动链正常归档、静默 payload 真实登记、旧 journal 后追加失败。逐项见报告 §12.3。
- **回归**：`bash scripts/node_test.sh --self scripts/lib/test_env_scope.test.mjs` → **70/70**，exit 0（原 65 项保留，2 项手工空 journal 改合法头部，1 项静默 payload 改真实启动链，新增 5 项）。`node --test scripts/lib/test_env.test.mjs` → 15/16，唯一失败在 HEAD `7f3208ef` 独立 worktree 同样失败，属既有借用测试与 owner 存活规则冲突，不是本批引入。
- **证据层级与限制**：Node 机制/回归级，使用真实子进程与文件系统；不是产品页面、真实模型或完整 Mix/Cargo 验收。失败注入只作用于本用例资源，`t.after`/`trackPid` 兜底回收。macOS 范围；本地提交未 push。
- **行为变化**：无头部/空/损坏旧 scope 不再自动归档，需要人工确认后显式允许或删除；这是保守恢复，不是产品行为。
- **关闭判断**：REV-01 的 §11.3 四条关闭条件已由实现与回归覆盖，待独立复核确认。REV-02/05/04、Rust `TempDir::drop` 与 B84 既有债务不变；B84 继续 `doing`。

### REV-01 第二轮整改独立复核 checkpoint（2026-11-14）

- **入口与基线**：[报告 §13](../../reports/2026-11-14-b84-implementation-review.md#13-rev-01-第二轮整改独立复核)；`fc8aecf43513f8a5fa24f5509a7fe679a9a197de`。本版只整改 REV-01；11 份被审源码指纹在探针前后未漂移，其他 WIP 保留。
- **已认可**：v2 journal 的 malformed/incomplete 保守处理、intent 先于 owned spawn、启动/登记失败的状态区分、真实启动链回归。独立自检 **70/70、exit 0、14.252s**，Job `wc_job_jPDSFtK7wsF8fxpI`。
- **REV-01（P1）仍开放**：必要 PGID 查询失败却闭合为 complete，以及外部 borrowed 完全不登记而 header-only 被判完整，均以真实启动链复现 **活 payload 被归档，随后原路径再生**；scope runId 分别为 `83c9f5d394157c97`、`38b58ecfada5bc5e`，不是 Runner Job ID。见 §13.3/13.4。
- **REV-01 新增回归的 P2 收尾缺口**：PID 文件观察在 5s 失败后，9.020s 时 suite/payload 仍活；外部终止后才报原始超时并退出 1。需在取得 PID 前建立有界兜底；另一新增用例也在等 PID 成功后才登记清理（静态确认），见 §13.5。
- **其他编号**：REV-02/05 本版未处理；REV-04 原缺陷通过保留，精确竞争回归仍未入库；REV-03/06 源码修复进展保留。本轮未重复跑这些未变实现的套件/页面。
- **验证边界**：新增证据仅为 Node 机制/回归与隔离故障探针，非产品页面、模型或完整 Mix/Cargo；所有探针自有资源已收尾。错误 marker 字段已剔除，年龄加速、注入范围及外层兜底均在报告说明。
- **关闭与平台**：先补必要组身份、外部借用覆盖及回归早期失败收尾，再按原任务推进 REV-02/05/04 和既有债务。A5 macOS 已验，Windows/Linux 不补验；B84 保持 `doing`。

### REV-05/REV-04 整改 checkpoint（2026-11-14）

> **后续独立复核已完成：**见[报告 §16](../../reports/2026-11-14-b84-implementation-review.md#16-rev-05-与-rev-04-整改独立复核)及下方最新 checkpoint。REV-04 已关闭；REV-05 的“创建即登记”仍遗漏 helper 内首次 ready 断言前窗口。下列实施者自检保留为历史记录。

> 本段对应[报告 §14](../../reports/2026-11-14-b84-implementation-review.md#14-rev-05-与-rev-04-整改结果2026-11-14)。只处理 §13.7 的 REV-05/REV-04 待补项；REV-01 的 §13.3–13.5 仍开放。

- **基线与改动面**：`fc8aecf4` 加工作区；改 `agent_run_cleanup_test.exs`、`test_env_scope.test.mjs`；未改 cleanup helper、`test_env.mjs`、产品、driver 或页面。
- **REV-05**：blocker/owned task 创建即登记 on_exit；`start_blocked_shutdown` 用 `:blocker_shutdown_received` 回执替代三处 `sleep`；临时失败探针证明断言失败后 on_exit 仍杀任务（marker `killed_by_on_exit`）；入库新增“清理兜底不依赖 tail cleanup”结构测试；cleanup **16/16**、`mix compile --warnings-as-errors` 通过。
- **REV-04**：`writePublicationRaceHarness` 双进程精确屏障；owner 停在首个 payload 写、waiter 停在 owner 存活判断；owner 发布退出后才放行 waiter；断言同 dir、字节正确、无 staging/重建；定向 **1/1**、scope **71/71**。
- **证据层级**：Node/OTP 机制级；不是真实页面、模型或完整 Mix/Cargo。失败探针临时、不入库。§13.5 的静默 payload 早期失败收尾仍未修；`test_env.test.mjs` 15/16 既有失败保留。
- **关闭判断**：REV-04 原缺陷 + 精确回归入库，可关闭；REV-05 关闭条件满足；均待独立复核。REV-01 仍开放，B84 保持 `doing`。

### REV-01 第三轮整改 checkpoint（2026-11-14）

> 本段对应[报告 §15](../../reports/2026-11-14-b84-implementation-review.md#15-rev-01-复核缺口整改结果2026-11-14)，回应 §13.3–13.5。REV-02 与既有债务不变。

- **基线与改动面**：`4112ecb7` 加工作区；改 `test_env.mjs`、`test_env_scope.test.mjs`、`scripts/lib/README.md`；未改 cleanup helper、产品、driver 或页面。指纹见报告 §15.1。
- **PGID**：owned detached 子进程在 `ps -o pgid=` 失败时回退到真实 PID，记录 `pgid_source=detached_pid`；`group=owned` 必须有 PID+PGID，`group=shared` 只按 PID 判活。真实 fake-ps 反例：owner 死、root 退出、同组后代存活 → `live_children` 保留；后代结束才归档。
- **外部借用**：`borrow_attached`/`borrow_released` 持久覆盖借用生命周期；borrowed 子进程以 shared 条目登记；未释放借用使状态为 incomplete，借用方 PID 活也进入 live 证据；attach 写入失败拒绝借用。真实双进程反例：owner 死、borrower/payload 活 → 保留；release + payload 结束后归档。
- **早期收尾**：`runInScope` 新增 `onSpawn`，两个用例在 spawn 后立即登记 PID；PID 文件不可见探针 5s 退出 1、`payload_left=0`（修复前 §13.5 为 9.020s 挂住）。
- **回归**：scope **74/74**、受影响子集 **7/7**；`test_env.test.mjs` 仍 15/16 既有失败，未扩大范围修复。证据为 Node 机制级，不是页面/模型/完整 Mix/Cargo；macOS；未 push。
- **关闭判断**：§13.3/13.4/13.5 关闭条件已覆盖，待独立复核。REV-02 仍开放；REV-03/06 保留；Rust 静态观察保留；B84 保持 `doing`。


### REV-05 与 REV-04 整改独立复核 checkpoint（2026-11-14）

- **入口与范围**：[报告 §16](../../reports/2026-11-14-b84-implementation-review.md#16-rev-05-与-rev-04-整改独立复核)；整改提交 `fd40df25`、报告/起始 HEAD `4112ecb7`。复核期间 REV-01 文件另有并行 WIP，本轮保留且不签收；REV-04 固定到提交镜像，REV-05 按执行前后指纹绑定证据。
- **REV-04 已关闭**：新精确竞争用例独立 **1/1、exit 0**；仅去掉二次 outcome 读取后，同一测试 **0/1、exit 1** 并准确重现旧错误。探针 `b47e24ff5f6e482d` 是外层探针 ID，不是 scope/Runner Job ID；两版子进程均自行清空，临时镜像已删。原 71/71 保留为实施者结果，本轮未重跑全套。
- **REV-05 进展保留但仍开放**：独立 cleanup **16/16**，scope `42c4d89dd4765a66`、exit 0；owned task 的及时登记、已返回 blocker 的兜底和 shutdown 回执均认可。剩余窗口位于 `start_blocked_shutdown/2`：创建后先在 463 行等待 ready，返回后调用方才登记 `on_exit`。
- **早期失败已确认**：隔离探针消费 ready/shutdown 回执后执行原断言，ExUnit 退出处理完成、shutdown 开始约 1061ms 时 blocker 仍活、stopper 已死；scope `bd92d00ae05dc8bb`，预期 exit 2。随后由探针自有兜底回收至 child_count=0，不算测试自身已清理。前一次 AST 构造错误单独记录于报告，不计项目失败。
- **下一步**：在 allocation helper 获得 blocker PID 后立即登记兜底；ready 回执先于 shutdown 发起；补 helper 未返回时的断言失败回归。无需重新扩为全量模型/页面批次。
- **其他状态与边界**：REV-01 第三轮整改及74/74记录保留、待另行独立复核，REV-02 继续按原条件处理；REV-03/06 和其他债务保持已有证据层级。macOS 范围；保留并行更新后的 B84 `deferred` 排期和恢复条件，整体未签收；本轮只改报告/任务/索引，未改实现、未 commit/push。

## 2026-12-05 数据库创建审批与历史库治理（作者明确授权，独立紧急子范围）

- 状态：**done**（仅本轮紧急数据库治理及工程收尾交付；原独立债务、环境补证仍 deferred；不代签整体 PASS）。

作者将数据库创建审批、数据最小化与工作树红线并列为最高项目约束，并授权本次历史数据库清理。规范唯一入口 AGENTS.md、画像中已确认约束及 quality-gates §2.5。本次重启 **B84 的数据库治理子范围**，不重开原 deferred 的其它 A/REV 项。先只读归类与实际清理可证废弃资源，再收敛真实创建入口及退出生命周期。以读写连接与真实路径归属、现役引用、证据保留价值、源数据/合成数据区别为判据；不为清理建库，不删作者/未知/有效证据，不用全局按扩展名删除。普通测试已具 owned scratch 回收，但原生 runner 把库置于 artifacts、旧批次进入 .history，证明生命周期覆盖不完整。明确禁止未经作者审批再启动新库或复制恢复；已有独立验证及失败不销账。

起始盘点（仓库内，未遍历用户数据目录或其它项目，非全机结论）：1344 个主数据库候选（1343 SQLite、1 零字节），1655 个 WAL/SHM/journal 等附属文件，逻辑字节 7,638,371,752；实际分配块统计约 8,306,327,552 字节（不代表 APFS 去重后独占）。原生/功能验收 1052、模型契约验收 125、tmp 61、其它 artifacts 96、其它 10。B94 已留合成原生尝试 01/02/04 三库；04 真实模型/原生失败原件属当前必要证据。核查活动连接、引用和来源前不做批量删除。B94/R19 仍保持未签收；新库审批与本治理子范围先于继续创建资源，之后恢复原 B94→R19。工程入口机器级门禁及全部历史清理结果需另以真实证据闭环，不以写规则代签实现。

### 首批历史数据库清理（2026-12-05 已执行）

实际盘点 2370 份版本化文本和 15427 份相关本地证据 manifest；检查已有 seed 来源、数据库头、真实前态表计数、当前引用、文件身份及打开连接。只读 SQLite 采用 mode=ro/immutable=1 且不对带非空 WAL/journal 的状态作删除推论；不得通过读取创建新库。运行中的 WebCodex 项目 Job 为 0，lsof 完整成功，仓库数据库打开数 0。冻结 25 个确定废弃测试库及 18 个同源附属文件；清理前逐文件校验真实路径、inode、大小、mtime、SHA256、Git 跟踪状态、附属文件集合与打开连接，不递归删除目录。实际删除 43/43 文件，14,434,304 逻辑字节，selected 无残留，创建数据库数 0。证据 `artifacts/b84-database-governance-20261205/cleanup-wave1-plan.json` 与 `cleanup-wave1-result.json`；plan SHA256 237311d178ebf0323cb6e8f8cfbba0d67c8ff165497080d5521fe0da13bf39c9。复查余 1319 主数据库候选（含此前零字节文件）和 1637 附属文件，逻辑 7,623,937,448 字节。B94 attempt 02 删除仅合成未输入库，保留 failure/seed/runtime/transport/owner 清理等原件；01 因直接引用暂保留，04 含真实模型与失败结果，保留。其他已有指向依赖或未证废弃/数据来源不明的库暂不删除。当前首批规模小，不宣称历史治理完成；按实际源/消费者/证据区分继续收敛存量，先复用已有机制，审批的执行入口强制收口仍未实现。禁止为验证门禁或清理生成新数据库；需要建库的验证须先取得作者明确批准，不绕开门禁。

### 第二批历史数据库清理（2026-12-05 已执行）

重新核实工作树、Job 和 lsof，无附加工作树、运行中的项目 Job 或打开的仓库数据库。基于现有 `artifacts`/ `tmp` 普通 SQLite 文件，排除带非空 WAL/journal 的候选，按文件长度和完整 SHA-256 进行只读重复盘点：56 组完全相同主库，84 份潜在冗余，逻辑 1,187,254,272 字节（不等于可立即删除或物理释放量）。保留 `request_cost_snapshot.mjs` 等实际消费的冻结源、R19 当前复核依赖、原始验收数据库。46 份可辨识临时/复核副本中，核同源原件、现役代码/配置及证据 manifest 引用后选定 37 份，另 9 份因外部引用或 R19 当前范围保留。历史报告对旧工作副本的记录不篡改；删除清单逐项登记相同哈希的现存原件路径，保留原报告、manifest、失败记录和原生传输证据。执行前逐文件核路径、inode、mtime、大小、完整 SHA-256、Git 跟踪、sidecar 集合、保留源与活跃连接；删除 37 主库、61 附属文件（98/98），378,306,560 逻辑字节，全部保留源复验 SHA-256 一致，无选中残留。证据 `artifacts/b84-database-governance-20261205/duplicate-inventory-wave2.json`、`cleanup-wave2-plan.json`、`cleanup-wave2-result.json`，plan SHA256 352b90551b5ce8182ef390378adf19aaef1876ee0ef55b9276044d245d911423。

累计两批实际删除 62 主库、79 附属文件、392,740,864 逻辑字节；重新盘点剩 1282 主库候选、1576 附属文件、7,245,630,888 逻辑字节（model-contracts 120 主库、slice-verify 1004、tmp 53）。新建、复制、恢复、备份数据库数均 0；未删除作者库，未改产品行为、未提交或推送。剩余重复组/独立数据库需核定现役证据必要性，不能把同名、年龄或重复哈希直接当删除许可。继续优先处理已退役测试/可重建临时资产与不再依赖的历史副本；不宣称清理全部完成，B84 仍 doing，创建审批执行入口尚未强制收口，B94/R19 仍暂停新库验证。

### 第三批历史数据库清理（2026-12-05 已执行）

围绕旧 R01 快照版本、已移除 Before 工作树的遗留副本、重复 seed-check 和未进入实际业务执行的合成失败前态进行清理。逐项核对冻结源、保留副本、现役质量脚本、证据 manifest 引用；独立合成库核实 interaction/run/provider 调用记录为空，零字节空库不含业务数据。共核定 18 个主库（11 个字节相同的重复库、6 个废弃合成未执行前态、1 个零字节文件）及 22 个附属文件，3 个候选因外部证据引用继续保留。执行前重新核对路径、inode、mtime、大小、SHA-256、Git 跟踪、附属文件集合、保留源、活动连接及 Job；删除 40/40 文件、540,631,040 逻辑字节，保留源 SHA-256 复验一致，选中项无残留。保留全部旧报告、manifest、失败记录及原始冻结源；以清理回执记录历史快照缺失物理副本到保留原件的映射。证据 `artifacts/b84-database-governance-20261205/cleanup-wave3-plan.json` 与 `cleanup-wave3-result.json`，plan SHA-256 0e1d3bb4c8857d6fda3c6880b0361850c20d9734cc7ccd97f88565ea48f1a263。

累计三批实际删除 80 主库、101 附属文件，933,371,904 逻辑字节。仓库重新盘点剩 1264 主库文件、1554 附属文件，合计 6,704,999,848 逻辑字节（model-contracts 112 主库、slice-verify 995、tmp 52）。本批新建、复制、恢复、备份数据库均为 0；未改作者库、产品行为或旧验收结论。剩余库继续按现役依赖和真实证据必要性核定；B84 数据库治理仍 doing，创建审批执行入口尚未强制收口。

### 第四批历史数据库清理（2026-12-05 已执行）

作者指出遗留规模明显不正常，纠正“默认保留、逐库证明无价值”的治理方向。AGENTS 与 quality-gates 已强化默认释放、例外保留；历史报告引用本身不再是永久保留理由。以同源合成 seed、确定性验收 Provider、批次终结及退出事实为组级依据，识别 317 个已结束合成验收库；保留 13 个实际现役注册、源/恢复或当前证据依赖，冻结 304 个可回收库及 304 个附属文件。执行前核对项目 Job、lsof、精确路径、Git 跟踪、文件身份与哈希，实际删除 608/608，252,612,608 逻辑字节，选中无残留，无失败。回执 `artifacts/b84-database-governance-20261205/cleanup-wave4-result.json`，plan SHA-256 7ac211f0b6a061f56112d2be666cd2381dc432fe7dd3dfe39ccc4987167839bf。累计四批删 384 主库、405 附属文件，1,185,984,512 逻辑字节；复查剩 960 主库、1250 附属文件、6,452,387,240 逻辑字节。所有清理新建数据库数 0，作者库与必要证据保护。上轮继续清理的工具调用被安全检查拦截，未发生删除；本次恢复后重新核已存在回执与实际运行状态，不重放旧清理。审批机制强制落地与存量治理仍开放。

### 第五批历史数据库清理（2026-12-05 已执行）

按默认回收原则处理已结束的合成实模验收及流式测试替身。确认本批 63 个主库（Strata 33、Splash 24、streaming_slice_verify 6）的合成 seed、终结与退出记录；其中真实模型测试保留 summary、已有持久化事实导出、模型调用或代理原始记录以及原生传输记录。排除 R19/B94/B91/R08/R18/R17/B82/AU15/B27/R01/R03 当前或源/恢复类范围，并核现役代码、注册入口和显式源/恢复依赖；不将单纯历史文档引用视为永久保留义务。执行前复核无运行中项目 Job、lsof、精确路径、Git 跟踪、文件身份、哈希和辅助文件集合。实际删除 159/159 文件（63 主库、96 附属文件），66,068,480 逻辑字节，无失败、无选中残留。证据 `artifacts/b84-database-governance-20261205/cleanup-wave5-plan.json` 和 `cleanup-wave5-result.json`，plan SHA-256 e7cf871df95a040de5ba722fac3dade74a80b3d3bf2c014dd63b56bedf59118f。全程不创建、复制、恢复、备份数据库。原生证据保留不等于重新签收原验收。

累计五批实际删 447 主库、501 附属文件、1,252,052,992 逻辑字节。重新盘点余 897 主库、1154 附属文件、6,386,318,760 逻辑字节（model-contracts 112 主库、slice-verify 628、tmp 52）。剩余大量 R01/R03 等历史实模库来自较大的原始 stage 快照派生，未将未知归属或真实作者数据盲删；部分仅存数据库目录的历史批次含非空 WAL，不能用忽略 WAL 的只读结果直接推定无数据。下一步以已确定的旧实验所有权和必要证据/源依赖为边界成组收敛，不重新建库、不为删除重复制造资源；B84 仍 doing，建库审批入口强制实现尚未完成。

### 第六至八批：单一常驻开发库裁决及历史库收口（2026-12-05 已执行）

作者最新裁决：“不要保留 正常来说 只留一个开发库就是够的”。AGENTS、项目画像与 quality-gates 同步：常驻 dev 唯一入口 `priv/ai_novel_studio_dev.db`；历史测试库全部退出，旧报告或未完成复跑不构成永久保留许可；任何跨次持有特殊测试库另获作者批准。真实作品数据及非业务工具缓存不属于历史测试库，不擅自合并或删除。

- 第六批：按已确认的历史测试、验收、dogfood、release-verify、隔离快照归属批量回收 871 主库、1120 辅助文件，5,781,126,008 逻辑字节，1991/1991 删除成功；dev/stage 主库及当时同源辅助文件哈希前后一致。plan/result 在 `artifacts/b84-database-governance-20261205/cleanup-wave6-{plan,result}.json`，plan SHA-256 9037039f90af100349828d515e384d9a92caabf9fb0f7bd969f1bacd50f3ec22。
- 第七批：只读完整比较 stage 与冻结 full 的 schema 和 36 张表所有行（text_factory=bytes 保留 UUID 原始字节），全部一致；早期工作快照为测试派生。四个 dogfood 快照均为 P1 合成验证作品；历史 dev 备份中唯一未命名作品无作品字段、正文、记忆或作者会话原文，原 work/session/agent/step/event/provider ID 在现 dev 全部存在；两份 invariant 恢复备份仅在此基础上含三组 I3 合成测试作品（原恢复报告保留）。旧 test_patch02/03/04 均空表，final_verification 为最终验证 fixture，build sidecar dev 库为空 schema。回收 19 主库、26 附属文件，515,751,936 逻辑字节，45/45 删除成功；七个保留库及其 sidecar 哈希一致。plan/result 在同目录 `cleanup-wave7-{plan,result}.json`，plan SHA-256 68384a5cd9473d0073d88ac3da5beb4562563019b2c64aa35c3202a02ceadced。
- 第八批：清理已无主库的历史 readonly-sqlite-side-effects 的空 WAL 和 SHM 两文件，共 32768 字节；回执 `cleanup-wave8-result.json`，无失败。

累计八批删除 1337 主库、1649 辅助文件，7,548,963,704 逻辑字节；本次第六至八批删除 890 主库、1148 辅助文件。历史测试库和已识别测试 sidecar 均清零。最终余 7 个 SQLite 文件（3 个实际作品/开发数据库 + 4 个 pnpm index），6 个保留数据库自身 sidecar，逻辑 89,408,048 字节。唯一现役常驻开发库为 `priv/ai_novel_studio_dev.db`；`priv/ai_novel_studio_stage.db` 是含 15 个作品、40 章、20 草稿的原始数据源，`data/workbench.sqlite3` 有 4 个作品（含“天龙”等）、4 章、7 草稿，均不属于测试库，不擅自删除；3 个历史验收 home 内的 pnpm index 与主 .pnpm-store index 是工具缓存而非小说数据库，不作为产品库治理。未创建、复制、恢复或备份数据库；保留真实作品文件及日志/报告/传输证据；未变更产品或推送。

历史测试库清理子目标完成，不等于 B84 全部 DoD。旧 R01 frozen full 路径、chapter_identity_audit 默认历史 dogfood DB、B94/R19 既有验收库等已回收，依赖旧文件的复核不能直接运行或宣称历史证据仍有完整 DB；保留报告与实际失败结果。后续依据现任务目标、天龙统一素材、单一常驻 dev 约束重锚验证设计，确需独立 DB 时先取得明确授权，禁止隐式重建或用 dev 作者数据承担破坏性测试。建库审批机器门禁及测试退出机制强制收口仍开放，B84 数据库治理继续 doing。

### 第九批：V1 遗留库退役（2026-12-05 已执行）

只读溯源确认 `data/workbench.sqlite3` 为 2026-04-21 的 V1 Python 工作台默认库（提交 `1d153ba24` 的 `server.py`），2026-04-24 后未修改，当前无运行入口依赖。作者明确确认其中旧作品与草稿不再需要，授权退役，无需迁移或备份。核文件身份、Git 跟踪及进程占用后删除主库及 WAL/SHM 共 3 个文件，372,736 逻辑字节，无残留、无失败；dev/stage 主库及同源附属文件哈希不变，新建库数 0。回执 `artifacts/b84-database-governance-20261205/cleanup-wave9-result.json`。累计删除 1338 主库、1651 附属文件、7,549,336,440 逻辑字节；在前次盘点基础上余 2 个业务库（唯一常驻开发库 dev 与保留原始作品的 stage）、4 个 pnpm index 及 4 个业务库附属文件。B84 强制审批/退出治理仍开放。

### CP1–CP5 数据库资源契约实施（作者 2026-12-05 批准）

状态：**done**（限定本轮实施交付）。设计锚点：数据库设计 §1.1、AGENTS 数据库最高约束、quality-gates §2.5。目标不是强迫作者 dev 承担所有测试，而是让路径与授权在打开前确定、普通连接不创建、临时库随已授权 owner 回收。

| CP | 责任与独立验收判据 |
|---|---|
| CP1 | 统一角色和绝对路径绑定，dev 唯一固定、release 用户目录、临时库有效 owner；无 stage/PID/cwd/旧目录回退。 |
| CP2 | 常规 Repo/SQLite 打开缺失路径失败，不自动创建；显式创建、复制、重置、测试入口只有具体授权才执行。人类确认由单独入口提供，不能由 AI 设置环境变量代签；同 OS 权限的外部任意命令不冒充安全隔离。 |
| CP3 | 复用 test_env 的 run/scope/fixture/进程收口；限额内分配、借用不重置、同源 sidecars 随 owned scope 回收；失败/取消及子进程收口失败诚实报告。 |
| CP4 | 原生 runner/证据读方、现役测试和 CI 入口消费同一物理路径，禁止 artifacts 持久化 DB 及整库历史归档；退役旧冻结库的自动恢复依赖，保持业务义务。 |
| CP5 | 先运行不建库的配置、拒绝、路径/所有权反例和纯逻辑回归；真实新建/迁移/重连/异常退出/复制与原生端到端需要另获作者具体建库批准，不以静态检查代签。清理前后 dev/stage 数据保持。 |

#### CP1–CP5 实施进度（2026-12-05）

- CP1：角色/绝对路径、物理路径与 SQLite no-create URI 分离；dev 固定，stage 不再作为运行默认，test 无默认库，release 只消费显式用户目录。配置与 umbrella 编译已验证。真实桌面连接仍需正向运行证据。
- CP2：复用 test_env 的显式人工授权，记录用途、来源、数量上限、run owner；普通 Mix create/drop/reset、Repo 路径缺失、Node/内存库/副本入口拒绝无授权操作。CLI 非交互环境不能代签；这不是隔离同 UID 任意命令的 OS 沙箱。正式 release 首次创建由真实用户确认，不属于工程测试授权。实际授权后建库及限额正向验收尚未执行。
- CP3：临时库归现有 run owner，计数覆盖主库、独立 fixture 与复制，文件身份支持 staging 发布；正常/失败/取消复用 scope 退出，已授权孤儿 run 仅在原有归属、进程、句柄与引用安全检查成立后回收，不归档整库。借用方不拥有清理权。真实 SQLite 文件、连接/WAL/SHM 与异常退出联动仍待验。
- CP4：主要 shell、Mix、Node、Python、原生验收路径已迁移；证据目录不再是常规 test DB 容器。旧 frozen DB 和跨次 replay 不再自动恢复；R01/R03 等须按当前业务义务重新锚定授权资源。现有无人值守 CI 尚无可信外部人工批准入口，DB 相关 gate 当前 fail-closed，不能签为已恢复 CI。涉及真实 DB 的测试族未复跑，兼容性仍待验证。
- CP5：无建库验证已实跑：database_resource + test_env Node/Shell 19/19；独立 Elixir 配置/拒绝 6/6；umbrella MIX_ENV=test mix compile --warnings-as-errors exit 0；Tauri cargo check --offline exit 0；真实 mix ecto.create/drop exit 1（预期拒绝）；无资源 Repo.config exit 64（预期拒绝）。未启动应用、未执行实际建库、迁移、重连、恢复或桌面端到端验收。不以这些局部证据代签 CP1–CP5 全部完成。
- 后续封闭条件：以作者另行批准的最小合成临时库数量和一次 run 为边界，实测创建/迁移/重连、资源限额、正常/异常退出、复制与隔离，再决定原生和 CI 的各自授权窗口；不得使用真实 dev/stage 承担破坏性测试，不得重建历史冻结库。

状态继续 **doing**，无提交、无推送。

#### CP1–CP5 继续实施与跨平台纠偏（2026-12-05）

作者明确指出本应用不是只跑 Mac，故 CP1–CP5 的产品契约与生命周期目标覆盖 macOS、Windows、Linux；原 B84 的 Mac 原生验收历史边界不等于新数据库治理的设计边界。已收敛同轮不同原生场景的独立 DB 路径/双向 owner 绑定；证据读方与 runner 消费同一分配，非绑定或不在本 run 的路径拒绝；原生/Release 验收预置获批资源，正式用户首次建库与工程预置分开。复制前核验源归属、未 checkpoint WAL/journal 及外部源打开状态，复制后核验源稳定性，不把 sidecar 当普通复制 payload；owner 正常收尾前核验子进程/句柄，不能收口则非零并保留待安全回收资源。此处是工程边界，不是 OS 对同 UID 恶意任意命令的隔离。纯检查入口不启动 Repo。

- CP1：修正 SQLite 本地 Windows 盘符 URI、Unix 路径、中文/空格及 Tauri 首次创建前路径校验；同时规范 owner 创建/借用/reap 的真实路径身份（Mac /var 与 /private/var）。当前明确拒绝 UNC、设备路径及 URI 歧义字符；正式用户目录仍由 Tauri 系统 API 决定。独立用例不再依赖仓库本地真实 DB。
- CP2：场景绑定只登记路径，不自行分配；申请、分配、复制仍须人工授权。Windows 工程进程树 owner 当前不足以证明退出回收，明确在授权前拒绝，而非生成不可回收库。不能把此拒绝签为跨平台 CP2/CP3 全部完成。
- CP3：修复不同批次误共享主库、复制一致性及收口条件；完整 Node/Shell 资源作用域回归第一次 88/96（8 项 Mac 路径身份不一致），统一 canonical path 后 96/96。Windows 原生 Job Object 等拥有者实现及真实 SQLite 回收、Windows 正式 sidecar 子孙回收仍开放；Linux 真实执行仍无证据。不能仅据代码分支/字符串测试签收。
- CP4：既有三平台 CI matrix 已加入独立无 DB Elixir 路径契约及 Rust 路径用例；Windows runner 与现 release 保持 windows-2022。历史冻结库重锚、依赖 DB 的 CI 批次人工授权入口和真实验收仍开放；没有触发远端 CI，没有推送。
- CP5：本轮 Mac 实跑 Node/Shell 96/96（包含完整 scope 原用例）、Elixir 7/7（含 Unix/Windows 路径规则），umbrella warnings-as-errors 编译通过；cargo check 通过，cargo test --offline --lib database_local_path_contract 1/1。独立三库正向 probe 已编写，尚未执行。普通继续不是建库授权；不运行任何可能隐式建库的验收，dev/stage 不用于破坏性测试。Windows/Linux 未实机验证。
状态仍 doing；CP3–CP5 不完整，不为完成率伪造 PASS。后续先完成 Windows owner 的正确实现及无库进程生命周期验证，并按作者明确授权完成有界合成 DB 正向验收及跨平台证据。

#### CP3 跨平台进程所有权实施与 CP4 无库门禁（2026-12-06）

- 复用一个原生进程所有权模块 `frontend/src-tauri/src/process_owner.rs`：Unix 进程组有界 TERM/KILL 与整组退出核对，桌面 sidecar 由父进程生命周期管道监视；Windows 采用不可继承 Job Object handle、先分配后释放的 bootstrap、active-process 核对及 kill-on-close。Windows 工程 helper `scripts/lib/process_owner_cli.rs` 复用同一模块，不另建平行进程实现。
- Tauri 在等待就绪之前登记 owner，退出与启动共享关闭门禁；移除正式产品中的验收专用环境识别/分支，Windows PATH 使用原生继承。test_env Windows 按已登记 job receipt 收口，缺 receipt 不报告成功；Unix 原有 process-group/borrow/reaper 契约保留。Windows 孤儿 scratch 的外部句柄核验与自动 reap 仍未闭合；Unix 工程 runner 的宿主硬退出仍依赖原有安全 reaper，不能把桌面 supervisor 的实测代签为工程 runner 即时回收。
- CP4：新增 `scripts/lib/process_owner.test.mjs`，只使用普通临时文本文件及真实子孙进程；加入既有 macOS/Windows/Linux CI matrix，在显式 rustc 构建后运行，不由建库或启动 Repo 触发。Windows 工程建库仍拒绝，待实机及回收证明后处理。CI 可信人工批准与旧 DB 验收依赖重锚仍开放。
- 本机实测：原 Node/Shell 回归 96/96；新增三组真实进程用例 3/3（根进程先退出、主动停止、宿主强杀，确认整树结束）；Rust process_owner 单测 1/1，Tauri cargo check --offline 与 git diff --check 通过。独立 rustc 工程 helper 编译有一条仅此入口未使用桌面 spawn_parent_watched 的 dead_code warning，不影响运行；Tauri 本身编译通过。Windows runner 当前离线，Linux 无实机结果，未触发远端 CI；Windows 代码尚未实际编译运行。
- 当时状态（历史）：doing。CP3/CP4 未全闭环，CP5 正向建库仍需具体授权。未启动真实数据库应用、未新建数据库/工作树、未提交/推送；保留并行 WIP，不以局部证据签收 B84。

#### CP3 跨平台执行环境核对与 Linux 局部验证（2026-12-06）

- Mac 实机 M5 Max/arm64，Docker Desktop 当前 daemon 为 Linux arm64 29.4.1；实际只读隔离容器请求 `--device=/dev/kvm` 失败（no such file or directory）。Colima 0.10.1 已安装，支持 `--nested-virtualization`，现有 default 为停止的 VZ/ARM64、4 CPU/8GiB/60GiB，nestedVirtualization=false。候选 Windows ARM 路径是独立 Colima VZ + nested KVM + dockur/windows-arm，须先证明 /dev/kvm 与实际 Windows guest 可用；不修改现有 profile 或服务。现有 Windows runner 仍离线；未创建 Windows VM。ARM Windows 不代签 Windows x64 release 整体。
- Linux 完整 Rust/Node 原生 owner 测试尚未运行：临时 `node:24-trixie-slim` 拉取先因非交互 PATH 缺 credential helper 失败，补齐现有 Docker helper PATH 后 registry blob 下载 EOF。Windows x86_64-pc-windows-msvc 目标 std 下载 TLS handshake EOF，rustup 已回滚，目标未安装（仅原 aarch64-apple-darwin），遗留 0 字节下载缓存。均不是代码测试失败。
- Linux 局部实测：使用已缓存 gitlab/gitlab-ce:17.11.3-ce.0 的独立 linux/amd64 容器，覆盖 entrypoint，仅运行 Python/Bash，不启动 GitLab、不挂载其现用数据。网络关闭、根文件系统只读、临时 tmpfs，仅挂载本仓库 `scripts/lib/process_tree.sh`（SHA256 5df4c7d3709019545bbbbdadfe98f52c6908cc9fe6e92748c6a816e2f2c2eb2e）。两个真实进程场景 2/2：根进程已退出、根进程仍存活，子孙均忽略 TERM，确认 KILL 后整组无非僵尸存活进程且独立 sentinel 未受影响。退出码 0；这仅证明既有 Shell 进程组回收在本 Linux 容器有效，不代签新 Rust supervisor/Node scope/桌面 release。所有本轮临时容器已退出并移除，未安装新镜像、未创建项目数据库或工作树。dev/stage 主文件 SHA256 与此前一致。
- 状态仍 doing：优先恢复可用 Windows 实机 runner，或在资源边界确定后建立独立 Windows ARM 验证环境；保留 Windows 工程建库关闭状态。CP4/CP5 未签，不因网络/环境受阻弱化验收。

#### 作者最新裁决：收回跨平台验证支线（2026-12-06）

多平台设计定下即可，当前不再推进 Windows/Linux 实机验证、交叉编译补证或 Docker/Colima/Windows VM 环境搭建。已完成的设计、代码和真实证据保留，Windows/Linux 未验证或未闭环项记为 deferred（不记 PASS）；既有平台验收义务留待对应平台发布前完成。此前“优先恢复 Windows runner/建立 VM”的下一步被本裁决取代。平台专属问题不再阻塞当前 B84 数据库治理子范围；但 Windows 工程建库仍 fail-closed，不放宽作者数据库最高约束。当前以 Mac 主工作树为本轮执行基线，先收口 CP4 现役路径/审批入口/生命周期消费及不建库验证，再执行独立授权的 CP5 最小合成临时库正向验收（已准备三库 probe，普通开工或继续仍非建库许可）。无人值守 CI 不自授建库权，依赖已删除历史库的业务验收须按其任务当前目标重锚，不为 B84 复活历史库或重跑所有 B87 业务场景。确认本轮资源治理闭环后恢复 B94，再完成 R19；不以平台延期替代数据库正向验收或抹去现有缺口。当前 B84 数据库治理子范围仍 doing，其余债务保持 deferred。

#### CP4 入口收敛与 CP5 实际授权通道阻塞（2026-12-06）

- 普通 Node SQLite 文件连接不再调用 provisionDatabase；读写/只读均绑定现有物理路径及 mode=rw/ro URI（Node 24.19.0 原生驱动支持 SQLITE_OPEN_URI），新增文件必须显式走现有分配/复制 owner。迁移 12 个 fixture builder 与 5 个测试构造入口，保留所有原业务断言；B71 故障注入改为消费现有场景资源绑定，不再推导 artifacts/database。CP5 probe 增加第四文件普通打开与显式分配拒绝断言，未实际执行正向建库。
- CI/Nightly/Release 的数据库准备与测试消费合为同一 test_env run，移除 pre-commit 旧 --dir；无人值守无批准仍明确非零，不新增自授许可或削弱测试。修正 NEXT 超出说明预算及状态锚点问题，原 doing 状态不改。无 DB 回归 96/96 Node/Shell、7/7 Elixir、变更 JS/Shell 语法、4 个 workflow/hook YAML 解析、NEXT 与 git diff --check 均通过。数据库依赖测试族、全量 static scan 和提交门禁尚未通过真实运行；不代签 CP4 全量验收。
- 作者针对上一轮限定最多 3 个合成临时库的验收方案回复“好开始”。CP5 实际入口仍要求维护者交互式终端，WebCodex 仅提供非 TTY 管道。本轮执行同一三库命令的无交互准入反例返回 64，空 scope 已回收、数据库创建 0；不模拟 TTY/代填人类确认，不伪造授权记录。真实终端以 node scripts/lib/test_env.mjs run --database-limit 3 --database-purpose 'B84 CP5 synthetic database lifecycle' --database-source synthetic -- node scripts/database_resource_lifecycle_check.mjs 进入，实际提示 CREATE 3；正向验收须另有真实执行及外层 scope_removed 证据。开发/历史 stage 主文件哈希与前次一致，存量 2 业务库+4 pnpm 索引，工作树仅原主树。未提交/推送（已安装 pre-commit 门禁依赖实际 DB，不借 CP5 三库范围扩大授权）。Windows/Linux 仍延期。B84 继续 doing，待 CP5 及最终复核后恢复 B94→R19。

#### CP2 对话授权与 CP5 三库专项正向验收（2026-12-06）

- 作者对本轮限定的三库方案及授权通道收口明确回复“同意”。授权入口现接受具体事前对话决策的调用方据实记录，匹配命令、用途、数据源、数量上限、受限父目录，再由唯一 test_env owner 生成当前 run grant；原人工终端路径仍消费同一 grant。无具体批准仍拒绝，不新增审批服务。记录是调用方对真实人类批准的证明陈述，不是 ChatGPT 签名或可信身份令牌；程序只能检查计划绑定及当前 run 额度/生命周期，不能验证调用者是否伪造批准内容或在另一次 run 重放同一陈述。此限制按同 UID 工程边界如实保留；不得用伪造记录或重放代替新批准。
- 无库回归：Node/Shell 98/98（新增批准方案绑定的纯正反例及实际准入拒绝）、Elixir 7/7、Node 语法及 git diff --check 均通过。
- CP5 一次真实正向 run `fc8933da48bf5717`，exit=0，实际分配 3/3（合成主库迁移、Ecto 物理路径连接、复制库独立写入、被 SIGKILL 子进程使用的 WAL 模式库；第四文件普通打开和显式分配均拒绝）。外层 receipt `tree_finalized=true`、`scope_removed=true`、`scratch_retained=false`；独立检查实际 scope 不存在。receipt：`artifacts/b84-database-governance-20261205/cp5-lifecycle/fc8933da48bf5717-57404-1.json`，SHA256 `aab8bd95516d6ab551d1a3b547c5775525f04fd62d128528119f9a032e8ebd2a`；不保留数据库。
- 现有两业务库主文件 SHA256 与执行前一致；仓库仅原 2 业务库+4 pnpm 索引及原业务库 sidecars。原主工作树未变化；本轮批准的三次创建已经全部消费，不允许自动重跑或追加。
- **CP5 最小真实生命周期专项已通过**。B84 当前仍 doing：本轮证据验证了实际核心机制，不覆盖全部现役 SQLite IO fixture/业务验收调用方，也不代签完整 static scan、pre-commit 或自动 CI。后者仍需核定必要测试及独立具体批准；跨平台发布补证继续 deferred。最终 Review 与分组提交尚未完成，未提交或推送，不能将 142 个混合 WIP 文件整体作为已验证改动。下一步只做范围内最终复核、处理确需的提交门禁与 B84 收尾，不重复 CP5 三库验收，不新建框架。

#### 最终 Review：旧数据库执行路径退役（2026-12-06）

作者要求彻查并删除已经失去职责的逻辑，不保留旧运行机制或兼容层。依据当前唯一常驻开发库、独立授权 run 资源契约和原生桌面验收边界，实施以下删除与收敛：

- 彻底删除 `scripts/stage.sh`、`scripts/verify_stage_process_ownership.sh`（338+123 行），移除 native runner 场景注册及 manifest 特例；非 release prod 不再有历史 stage 启动方式。诊断脚本不再从 dev 自动回退 stage。保留真实 stage 作品数据，保留现役 Tauri sidecar/process_owner 进程生命周期义务；删除旧启动器不代签实际 release 验收。
- B28 退役 `copy-source`、旧失败批次数据库副本恢复、特定历史源码变更校验及跨批次拼接 wire/AX/日志/报告分支；原生 48 项矩阵及两个只读 followup 判据仍保留，截图要求统一回 8 张。同一次真实 run 的采纳、刷新、阅读投影、缺目标、上下文与隔离义务不删除；原历史补测中的范围标题、零采纳及原数据保护仍须在需要时以现役同源场景重锚，不把旧分支删除当作语义 PASS。
- B71 退役 `restore-pending`、restored-pending 旧整库来源验证/复制、专用驱动/核验及无消费者的旧纯判据；保留现役 pending/accept/discard/Why/同一运行内的 refresh/resume/backend restart 与持久业务检查。历史已交付候选恢复的验收义务按当前产品路径重锚，不恢复历史库。
- R01 删除 `request_cost_reference_source_check.mjs`（135 行）及写死 2026-11-13 full 路径/SHA/provenance 的 `rebuild-snapshot`；完整副本 owner 不提供任何历史来源或输出范围默认值，必须显式输入来源及固定路径、SHA、输出范围，并由既有资源 owner 批准。保留实际行/引用日志、完整副本一致性、restore/preflight/prepare/capture/verify 等当前契约；R01/R19 真实来源须按其任务重新锚定，当前不自动生成历史副本。原旧路径测试改为无默认来源/错绑定在读取前拒绝的独立纯反例。
- 现役 README、注册、CLI 和 import 同步删除相应引用；旧报告、历史验收原件和必要业务义务保留。旧 replay 环境输入只保留明确 fail-closed 拒绝，不再有执行分支；旧测试目录变量只在环境清理及拒绝/隔离反例出现，不作兼容路径。
- 延续前一轮 Review：对话授权完整计划绑定新增明确的全新 archive 证据目录，执行前原子预留既有证据位置，防普通调用意外重复消费同一具体决定；同 UID 任意代码仍不是密码学可信审批。字面 fixture 不允许 DB/sidecar，构造 fixture 在发布前要求真实已分配库与一致性；计数证据读取失败不跳过外层收尾。原有 CP5 三库 run 已消费，不因改动而擅自重跑。
- 验证：本机变更 JS/Shell 语法检查通过；12 个 Node 无库规则/作用域/现役 B28/B71/R01/manifest 测试文件共 299/299，Elixir 独立资源契约 7/7，NEXT、git diff --check 通过。此次删除路径的旧符号/入口无现役执行引用；未执行需要真实库的 IO/full suite、桌面业务回归及提交 hook。保留 CP5 原真实专项证据与新增纯反例，最新完整正向链及提交门禁尚未独立签收。B84 继续 doing，非 Mac 实机延期，未提交/推送，不混入并行 WIP。

#### 最终 Review：R01 现役资源契约与历史路径脱钩（2026-12-06）

- 彻查剩余 R01/R19 消费后，不删除仍承担现役请求成本、3/10/20 真实输入、原始引用日志/运行清单和同源 A/B 义务的通用测量 owner。删除 manifest 对 `artifacts/model-contracts/b87-r01/.../source-snapshot/` 的强制布局与合成路径占位；快照位置使用规范化绝对物理路径，创建、manifest、preflight、restore、prepare 同源。preflight/restore 复用 verifySnapshotFiles，要求两个副本实际属于本批准 run、目录绑定一致、无待 checkpoint WAL/journal、字节一致；prepare 消费同 run 冻结 full 而非再打开原作者源库，并核对恢复记录与实际 manifest。缺业务内容/引用签名的旧快照不再补写兼容；零条真实引用是合法非负计数。
- 同步修改现役 fixture 的真实发布位置、独立目录错绑反例与原有字节篡改/缺表反例（缺表反例需保持两份快照字节相等才能到达原 SQL 判据），不改变真实成本/语义门槛。R01 批次入口在写日志/启动 runner 前要求已批准 owner；注册 YAML、R01 卡和 README 不再要求已删除的 2026-11-13 固定源、15 部作品、240 条引用或历史回放输入作为当前运行基线。历史记录保留，R19 最终同源素材与 B94 完整 DoD 不变。
- 最新验证：8 个 Node 无库规则/作用域/成本测试文件共 186/186（含新目录错绑反例）；Elixir 7/7；73 个变更 JS 与 10 个 Shell 语法检查无错误；R01 YAML 解析、NEXT 与 git diff --check 通过。存量 dev/stage SHA256 不变。累计明确删除 3 个文件、596 行（stage 启动、stage 专用验收、历史 R01 固定源诊断），此前 B28/B71 跨批次 DB replay 与 R01 固定重建/兼容分支也已删除；对应现役引用已核查。实际 SQLite IO fixture 及新同 run 原生成本路径尚未实跑，不用纯回归代签。
- 本轮未创建数据库、未重复 CP5、未使用真实作者库做测试、未新建工作树。B84 当前仍 doing：历史退役和现役资源绑定的代码收敛已推进，最终须依据当前实际 IO 消费及适用提交门禁完成最小有界验证（已有三库 CP5 证据仍有效于其执行版本，批准额度已消费），不为收尾重建历史库。没有提交/推送，不混入 B94 等其他 WIP。Windows/Linux 继续延期；不再扩展治理或平台范围。

#### 最终 Review：最小 IO 复验与提交门禁准备（2026-12-06）

- 核到 R01 preflight IO 用例复制了完整 source/full/work，但 native manifest 仍绑定原模板目录。已修改现役用例，仅复制必要 full/work 快照（少创建 1 个独立 source 副本），先分别证明冻结 manifest 错绑与 snapshot manifest 错绑被拒绝，再显式绑定实际副本；保留原 frozen/hash/内容/目标作品/运行清单/恢复不覆盖反例。现有 prepare 正例增加共享资源实际 preflight 通过断言，不新增平行 fixture 或测试脚本。语法通过，未执行 DB-dependent 用例。
- 最新实际无库门禁：quality_manifest_check 通过（42 scenarios / 1 drafts / 43 manifests，B94 新 native 场景尚缺 manifest 的 warning 归 B94）；frontend_audit --quick 27 PASS/0 WARN/0 FAIL（快速模式不构建）；NEXT、git diff --check 通过；dev/stage 主文件 SHA256 不变。历史 b27 snapshots JSON 中旧 DB 路径是原始历史证据的声明，不改写历史事实；现役代码中旧变量只作清除与拒绝测试。
- 最小后续批准计划（尚未获本次具体批准，未执行）：一个现有 test_env owned run，合成来源，最多 9 次 DB 分配。选取 request_cost_capture_io.test.mjs 两个现役用例（“冻结边界：history/frozen=false 不能 preflight；快照 hash/内容/运行清单/目标作品不符拒绝”与“prepare：冻结 manifest + 真实 seed/DB 生成不含作者文本的 config”）。同 run 共享 source/full/work 3 库；前一用例必要快照副本 2 + 恢复目标 1；后一用例初始 batch 模板 1 + 工作副本 1；另 1 库由 novel_test_db_prepare 迁移并供 I3 提交门禁与必要静态扫描中的现役场景不变量复用。只在系统临时目录的本 run 内分配；不使用任何作者数据、不调用真实模型、不启动真实桌面、不保留 DB。保留唯一批准与实际退出回执，额度耗尽或任何实质失败不自动重建/追加/绕 gate。计划仅证明上述变化边界，不代签全量业务套件或 R19。
- 现有三库专项批准已耗尽；普通继续不构成另行批准，当前新增数据库 0，未创建工作树，未提交/推送。B84 继续 doing；最后必要的真实 IO 与提交门禁经明确批准后再执行，按实际验证证据及混合 WIP 边界独立分组收尾，不再拓展历史路径重构。

#### 作者复核：预检不复制数据库（2026-12-06）

作者质疑 R01 预检复制整套源夹具的合理性。确认预检职责仅为只读准入判断，不因修改 JSON 声明而复制 DB。上一节“只复制 full/work”的处理仍属不必要复制，9 库批准计划撤销（从未执行）。已删除 capture IO 预检中的 source/full/work 副本、额外 restore 及复制专用 import；预检只借用同 run 共享冻结资源，独立 JSON 副本验证未冻结、错路径、hash、目标作品、输出冲突，核共享模板哈希不变。快照自身声明错绑与两种实际运行清单不一致反例由已有独占 snapshot IO 用例持有；恢复的 hash 篡改测试直接改自己的可变快照，不再另复制 full/work，保留已存在目标拒绝、权限及无目标残留断言。prepare 复用已经恢复的 batch 验证不覆盖。不新建测试体系，不降低原有独立判据。两份 JS 语法与 git diff --check 通过；真实 IO 尚未执行，新增数据库 0，dev/stage SHA256 不变。

仍需区分预检不额外分配，与上游 fixture 首次物化会生成 source/full/work 三份库的既有设计；不能把后者称为零建库。原 full/work 均为字节相同的只读基线这一重复职责应先核是否有现役必要性，再核最小验收额度；不再申请先前 9 库方案，也不因旧测试要求保留无用镜像。作者未批准新的建库范围。未提交、未推送，B84 保持 doing。

#### 作者纠偏：按全项目架构与交付价值收口（2026-12-06）

作者要求从整体软件工程与技术架构出发，不在局部测试不断钻细节。按项目画像（未发布、个人长期桌面应用、系统重构）、愿景与 AGENTS 现有设计原则，回到 quality-gates §2.5 的统一责任与独立性规则：

- 产品层只承担正常作者操作、持久化、平台路径与进程生命周期，不感知验收；工程入口与既有 test_env/Repo 测试支撑承担资源选择、授权、隔离、回收。证据层消费已确定资源及其事实，不拥有第二套 DB 管理机制。按场景真实读写行为与独立状态需求选择纯验证、共享只读基线、Sandbox 事务或独立运行库；不以文件数量、测试数、历史结构或局部通过作为架构正确性的目标。
- R01 full/work 的相同冻结职责及强制相等已核实；同 run 已冻结合成源可直接充当基线，外部可变作者源不能因此混入可写实验。此前预检重复复制已删除。后续若当前实际成本测量需要该链，按统一基线/运行状态分离原则删除冗余镜像及关联协议；不为历史诊断提前展开另一次大型局部重构。保留现役同源可比性、实际引用/清单与完整数据隔离义务，未验证不签 PASS。
- B84 本轮完成判据是统一资源契约及其现役工程入口的安全、正确、可执行、可维护，而不是全面优化所有历史 IO fixture。优先核定共享机制及真正阻塞当前研发的门禁，避免重复的局部优化扩大收尾范围；只修当前必要根因，不增加审批服务、生命周期框架或任意特例。既有完整三库专项、退役清理和无库证据保留，但最新真实 IO 回归及提交门禁仍有缺证，普通 CI 无批准的 DB 检查仍 fail-closed；不借此宣称全部门禁恢复。
- 当前混合工作树实查 164 个变更路径（其中 scripts 102），HEAD 1a294f28，index 空；不能将其整体归为 B84 或整批提交。按已确认边界收尾、核必要资源授权与验证，再隔离提交，恢复 B94 完整 DoD → R19。不另开工作树，不增加平台环境，不重复三库验收或恢复历史 DB。当前 R01 仅完成只读调用链职责核对，未实施新一轮镜像协议重构。本轮只调整工程设计中的过时接口及收口安排，未建库、未提交、未推送；B84 仍 doing。

#### 方案 B：全项目工程运行体系收敛（2026-12-06 作者批准实施）

沿用原 B84，不另建基础设施任务。既有 CP1–CP5 的路径、审批、资源生命周期、现役入口及独立验收义务保留；以下 C1–C5 为其最后架构收口的实施顺序，不因改名重跑已通过的专项。

| 检查点 | 责任和退役范围 | 独立退出条件 | 状态 |
|---|---|---|---|
| C1 工程入口与门禁 | 现有扫描、Hook、CI/Nightly/Release 按实际资源需求分层；删除静态扫描前置建库与每次 commit 的 I3 强制建库；完整集成不变量保留。 | 无批准时无库检查仍执行，DB 组明确 blocked；有限报告不能签收 full；真实失败不豁免。 | doing |
| C2 所有权 | 统一批次 owner，已删除旧 detached 监督器/重复 PID；复用原生 supervisor 承载 DB run 宿主退出，实际嵌套借用按可核身份收口。 | Mac 普通进程/文件正反例已验；真实 DB/原生退出链并入 C5，非 Mac 补证延期。 | doing |
| C3 数据与证据 | 已迁移 R01 唯一冻结基线及独立可写批次，删除 full/work 双镜像和重复字段；保留独立事实判据。 | 无库回归及实际调用审计已验，必要 SQLite IO 实证并入 C5。 | doing |
| C4 退役 | 已删除 stage 启动/专用验收/R01 固定源/独立 detached 监督器（4 文件909行）、无消费者 copyScopedTree、旧双镜像、原生模式选择、重复传参与归属豁免；旧请求仅明确拒绝。历史证据不改。 | 现役引用与无库回归已验，C5 复核集成不回退旧路径。 | doing（实现收口） |
| C5 集成与交付 | 按下方最小批准计划实测现役资源/后端/原生链，独立 Review 并隔离混合 WIP 分组提交；再恢复 B94 完整 DoD → R19。 | 最新实际证据、资源回收、作者库不变；未授权/缺证不签收。 | doing（待具体建库批准） |

作者数据库/工作树最高约束仍生效，既有三库批准已消费。本次同意方案不授权新的库或工作树；不改平台环境、不新增审批或资源服务。所有未知的人工消费者、远端 CI 审批机制与尚未执行的 DB/平台证据如实登记，不将暂时阻塞通过新增历史兼容代码解决。

#### C1 实施与本机验证（2026-12-06）

- 现役扫描入口按真实资源需求分层：静态组不准备数据库；完整组保留 I1/I2/I3/N-NARR/I-CACHE，未批准明确 blocked，退出 65（存在其他真实失败时仍非零）；static-only 独立报告、不得冒充完整签收或覆盖完整基线。
- pre-commit 收敛为无库的 staged diff 检查及 frontend audit；CI/Nightly/Release 保留数据库准入和必要集成检查。CI 原有 87 个 Node 测试文件按真实 SQLite 依赖划分为 19 个 IO 文件及其 68 个无库补集，保留原测试集合；未获批准不执行 IO 组。远端真实授权通道尚未核实，不签远端 PASS。
- 生产持久化路径校验与测试工程准入分离，测试 adapter 仅在 test 环境加载；release 参数、安装包及端口预检早于数据库准入和隔离 HOME 创建。工具链测试改为约束现役准入、绑定、恢复/准备顺序，而非已删除的 reset 函数。
- C4 已确定无消费者的 copyScopedTree 删除，不增加兼容包装。C2/C3 尚未实施；后续优先收敛真实所有权消费者，不提前扩大 R01 局部重构。
- 实际本机证据：CI 68 文件无库组 2109/2109；独立 helper 27/27（修正现役工具链断言后）；资源契约与 scope 测试 101/101；无库 Elixir 8/8；release 前置专项 8/8（已计入 2109）。CI IO 无批准实跑明确 blocked/65，未启动 SQLite 用例。MIX_ENV=test 编译及 warnings-as-errors 通过。真实 static-only 完整范围 21 项：14 pass、5 not_selected（数据库运行时组）、2 工具非零（Credo/Gitleaks）；处置后仅 B94 session_message_read.ex:78 nesting 为未解决阻塞，未改 B94 业务或放宽 disposition。静态报告先于最后一次工具链测试/注释调整，不作为最终全树签收证据。
- C1 代码实现及本机资源分层机制验证已完成；完整 DB 集成、远端 CI 与全树门禁仍未签收，C1 保持 doing，B84 不标 done。既有三库批准已消费，本轮零新增数据库、零新增工作树；未提交、未推送，不混入并行 B94 WIP。

#### C2 现役批次所有权迁移（2026-12-06）

- C1 复验：最新实际无库 CI 补集 2109/2109、release 预检 8/8（已包含）、scope/授权初次 101/101、Elixir 8/8、前端 audit 27/27。真实 static-only --quick 扫描 13 pass、2 工具非零（Credo/Gitleaks）、1 quick skipped、5 not_selected；唯一未处置阻断是 B94 session_message_read.ex:78 Nesting，保留真实报告，归 B94，不降低门禁。期间 release 文件 revision 已变化，核读最新实现并复验，拒绝覆盖并行修改。C1 分层机制已验，完整 DB/远端集成证据待 C5。
- 现役 `dogfood_run_detached.sh`（313 行）已整体删除；AU08/AU12/AU15/Q1C/UA01/VS00G 六个 native batch 删除 --detach/--status/nohup、自管 PID 文件和兼容执行模式；连同 B27 request-source batch 共七个入口改为严格单 tag、先核已批准外层 owner 再开始证据写入/进程/Provider 准备，去除无消费者的 runner.pid。场景业务驱动、预注册、typed wait、实际状态/日志、失败证据与模型卸载义务保留。长跑由现有受监督 Job 或前台终端持有完整 test_env run，不另建管理器。现役 README 已迁移；历史 B37 记录及 native_run_manifest 对旧终止/源指纹证据的只读消费保留。
- 无库回归新增七入口的非法/旧参数（64）、未授权合法请求（65）与无 artifacts 副作用反例；scope/授权/入口 102/102。现役脚本静态核查未发现原 nohup/start_new_session=True 等独立脱离启动路径，不把 test_env 按明确 owner 创建进程组的机制误作旧 detached。宿主 owner 被 SIGKILL 等异常退出的工程整树回收仍需复核，不以本次入口退役代签 C2。
- 历史 P1 原生证据读取旧断言要求数据库仍存在，实际 cleanup-wave6-result.json 已记录其主库及 WAL/SHM 回收。清除证据 fixture 中默认创建的假 SQLite 文本文件与旧持久 DB 存在断言；保留历史 pass/scoped、失败优先、原始 transport/AX/指纹和缺证义务，明确当前实际 DB inventory 为空，不复活已删库。native_run_manifest 21/21（含本机历史证据）；quality manifest 42 scenarios/1 draft（B94 新场景待登记 warning 保留）；NEXT、git diff --check 通过。
- 本轮实际新增 DB=0，dev/stage 主文件 SHA256 不变，唯一原主工作树保留。未提交、未推送、未执行真实原生/模型或 IO 数据库回归。下一步只收口 C2 异常退出责任与必要普通进程验证，随后 C3 统一基线/运行状态、删除 R01 冗余镜像。C1/C2/C4 继续 doing，不扩大工程框架或复建历史数据。

#### C2 宿主异常退出与 C3 冻结基线收敛（2026-12-06）

- C2 复用已存在的 process_owner.rs/工程 CLI 控制协议，Unix 工程监督器以实际直接父子关系检测宿主退出，登记后才放行真实 owned group；获批准 DB 外层 run 必须消费 native owner，无自动构建，普通 Unix 无库检查保持轻量。监督器未确认时不擅自强杀 Unix supervisor 或删除仍可能有 writer 的目录。对已实际核实 Unix 祖先与同组关系的嵌套 borrow 记录，恢复时必须同时核对应 registered supervisor 已退出、有效 drain 和借用 PID 已结束，才能判定中断 lease 已收口；未证明外部借用与启动窗口仍 fail-closed。未新增资源管理服务。
- 实际 Mac 无库 native tests 7/7，含桌面管道/工程控制协议各 root exit、stop、parent SIGKILL，以及真实 test_env owner 强杀且嵌套 borrow 无释放回调，实际普通文件句柄/父子退出、drain 与 reaper 回收（非 DB scope 归档）均通过。普通 scope/批准边界 102/102（既有未知/外部借用保护反例保持通过）。已显式构建 ignored target/process-owner 原生 helper；Rust standalone 有既有未消费产品 spawn_parent_watched 的 dead_code warning。Windows/Linux 实机延期，实际 DB scope 的删库回收及真实桌面特殊进程归属需 C5，不以纯实测代签。
- C3 删除 createCompleteSnapshot / assertFrozenFullPath / verifySnapshotFiles 和 full/work 双镜像协议；freezeBaseline 只绑定已批准且已分配的 checkpointed 现有库，前后核 SHA，唯一 snapshot.path/sha256，元数据目录不创建数据库；verifyBaseline 复用实际资源身份。共享 20 表 capture fixture 由 source/full/work 三库收敛为直接使用同 run 已构造的一个只读基线；14 表 snapshot fixture 按独立查询职责保留且默认直接复用，只在真实破坏性 case 需要变异时显式隔离一个副本。restoreSnapshot 只为独立可写 batch 调用已有 copyDatabaseFile，恢复初始 SHA 必须实测等于基线才写不可覆盖回执；prepare/预检/manifest 同一基线，不重复源 SHA 或虚构位置。不改真实作者库，不为历史快照补字段或留双轨；schema b87-r01-frozen-baseline/v1。保留原运行清单、durable 拒绝、引用日志、逐表/业务 canon、setup 独立判据及同源 R19 义务。
- 实际纯成本回归 86/86；最新 68 个独立 Node CI 文件 2109/2109，含迁移后的纯成本判定；最新 native owner 7/7、scope 102/102。变更 JS 77、Shell 16 语法通过；现役源码未发现旧双镜像函数/文件/字段执行引用。真实 SQLite IO 19 文件组未执行；不重跑已用完批准额度的 CP5，不代签新协议。最终只对当前实际必要 IO 核定最小资源计划，另获明确批准。
- C1 已实测分层但完整门禁未签；C2/C3 主要实现与无库机制证据已具备，C4 只清理确认的剩余现役旧 runner/字段/文档与专属测试，C5 做必要真实 IO、门禁与分组提交。禁止扩展框架、恢复历史库或混入 B94 业务 WIP。本轮未提交、未推送，B84 保持 doing。

#### C4 退役收口及 C5 最小验收计划（2026-12-06）

- C4 已移除 tauri runner 内部无第二执行面的 NATIVE_SYSTEM_DRIVER 选择与判断、十个原生批次及 quality_accept 的旧传参，迁移现役 registry/manifest/README 和专属测试；仅入口明确拒绝遗留非原生命令和历史 replay 请求，防止旧命令误触发实际写入，不保留旧模式或历史数据库恢复实现。删除 reaper 的 allowUnverifiedChildren 参数、CLI 豁免与对应已无效的正向断言，保留无法证明归属时不回收的反例。发现两处实际质量测试 fixture 在复制 test_env 时缺真实 database_resource 依赖，修正依赖而非伪造 grant。工程验收/release-layer/原生代理/verdict 60/60、quality manifest 42 scenarios/1 draft/43 manifests（B94 待登记 warning）、NEXT、git diff --check 通过。已有 C1–C3 无库实证保留，不重跑以凑测试数。
- **C5 计划尚未获本次具体建库批准，以下均未执行**。不重复原三库 CP5（其授权已消耗），以一个新的已批准 test_env run、同一系统临时父目录下唯一 owned scratch 为边界，合成数据，无外部真实作者数据、无真实模型生成、无新 worktree、无跨平台环境。拟新增最多 **7 个**数据库，其中前 6 个用于实际后端及必要 R01 IO，最后 1 个仅在真实 Mac release 启动路径确证隔离且当前源码包就绪时消费；条件不成立不创建，不以旧 release 代签。数量为累计分配（包括副本），不是峰值驻留数。
  1. 主测试库 1：`novel_test_db_prepare` 一次迁移并绑定，先执行现有后端测试（正常测试环境 stub；禁止真实模型/额外分配）与 `ai_static_scan.sh --top 10` 的完整 I3/I1/I2/N-NARR/I-CACHE 门禁，串行复用此库及 SQL Sandbox，不 reset。实际失败归责任任务，不以改变断言、历史豁免或 quick 报告通过。
  2. R01 20 表 capture IO 3：只选 `request_cost_capture_io.test.mjs` 的“预检只读共享快照”及“prepare：冻结 manifest”现役用例。唯一只读合成基线 1、初始 batch fixture 1、必要可写 case 副本 1；共同证据夹具不含 DB。实际验证 freeze 不建镜像、错绑/篡改/目标作品拒绝、恢复不覆盖、初始字节和 setup/引用/运行前态对账。不执行整套历史成本测量。
  3. R01 14 表 snapshot IO 2：仅选“冻结防护”与“preflight 在关键运行表缺失时直接失败”两个现役用例。该独立 SQL 投影的合成模板 1、必要缺表破坏性反例的隔离副本 1；不为纯 metadata 反例复制库。共享模板不能被破坏性 case 修改。
  4. Mac 当前正式桌面生命周期 0–1：仅在安全预检确认当前源码 release bundle、真实 Tauri 数据路径位于批准 scope 下（不依赖未经证明的 HOME 重定向）、端口可用、实际启动不会触碰作者 DB 后，运行既有 release_app_lifecycle_check.sh cold-start，一份新合成 profile DB；启动/实际连接/正常退出及 owner 回收，不运行模型或额外业务场景。无法确认隔离或当前包就绪即 blocked，不以消耗额度试错。
- 受限实际位置：同一个 canonical 系统临时目录下 `ai-novel-test-run.*`，primary 为 `database/ai_novel_studio_test.sqlite3`，R01 fixtures/work 为现有 materializeFixture/createWorkingCopy 的 run-local 路径，release 可选为该 run 的 `release-home/.../Library/Application Support/com.ai-novel-studio.app/profiles/release-verify/ai_novel_studio.db`；证据写现有 `artifacts/b84-database-governance-20261205/` 下全新审批回执目录。事前再核实际命令与 source/路径/上限匹配，具体批准后执行一次；不自动追加、重试或建备份。完成/失败/取消后先收口进程和连接再回收全部实际新 DB 及 sidecars，核 scope/claims/回执、dev/stage 原 hash、唯一工作树。不批准不执行。7 是限额而非必须耗尽。真实整套 19 个 SQLite IO 文件及远端 CI 不在这次最小本机专项承诺内；是否必须补测据真实变更/缺证判断，不代签未跑集合；非 Mac 平台继续延期。
- 当前没有 commit/push，混合工作树约 190 个变更路径，index 空；本次仅 C4 迁移与必要 fixture 依赖修正，不把全树视为 B84。B84 仍 doing，待真实验收证据及分组提交才签收。后续以已有 C5 计划为边界，不再扩大工程体系。

#### 作者最高原则：禁止测试的测试，C5 批准与资源减量（2026-12-06）

作者明确同意前述最多 7 个合成临时库的 C5 验收并要求删除测试的测试，列为最高原则。已更新 AGENTS、项目画像及 quality-gates，优先执行新原则。以真实产品/独立非测试工程能力为被测对象，区分直接产品断言与 verifier/driver/fixture/Stub/专用测试编排的二阶自测；后者应连同专属数据、门禁执行及现役索引一起删除，不改真实历史证据、不移除直接业务义务。不建立新元测试或自动检测框架。

原计划的 R01 20 表 capture 验收器自测（3 库）及 14 表 snapshot 验收器自测（2 库）不再有充分的真实验收用途，**撤销这 5 个分配项**，不复跑其测试。新批准仍仅覆盖原范围内实际必要的主测试库 1 及条件成立才创建的 Mac 正式桌面生命周期库 0–1；当前目标 1，累计上限 2，未使用额度不改作其他用途。直接运行真实后端测试及现有完整工程门禁；新批准不免除原数据来源/路径/隔离/回收条件，不自动重试。R01/R19 的真实业务测量由实际原生场景承接，不以历史 verifier 自测代签产品验收。当前先清理真实元测试消费者，保留产品层测试与当前主线；按执行结果追加事实。

#### C5 真实结果与作者进一步裁决（2026-12-06）

- 作者要求禁止过度假设的测试与防御代码，与禁止测试的测试、数据库及 Git 工作树并列最高原则。AGENTS、项目画像、quality-gates 已同步；实际可达性依据现役 producer/consumer、状态不变量、依赖/故障机制及当前运行形态，不为逻辑上可想象却无实际触发依据的情况维持防御分支。真实外部输入、并发、故障、数据安全及权限风险不因低频而移除。按整体责任边界清理，不把审查变成无界新基础设施任务。
- 已执行批准子集 C5 run 80fdccaf44995f6c：八个产品 app 共 4125 项，4124 通过；唯一失败为 NovelPersistence.RetireAgentRunPolicyMigrationTest 在申请独立旧 schema 数据库时被一库额度拒绝（未进入迁移业务断言）。保留该真实产品迁移保护，不能因失败或额外库需求归为套娃/过度假设。原一次批准已消耗；不得挪用取消的五库用途或原 Mac release 条件额度。完整门禁 19/21 检查通过，全部五组实际运行时不变量通过，前端通过；Credo 未处置阻断属 B94 session_message_read.ex:78，Gitleaks 命中已有处置。初次连接有 database is locked 日志，不把日志当另一个已证失败用例。实际回执 artifacts/b84-database-governance-20261205/c5-product-gates-20261206/80fdccaf44995f6c-18995-1.json，exit 2，database_claims=1，tree_finalized/scope_removed=true，scratch_retained=false；实际目录不存在，两份作者 DB 主文件 hash 不变。没有重建或复跑。
- 本次在前次清理基础上删除仅供自测使用的 manifest_fixture、AX 行为自测 Swift、两份派生 AX/请求样本、PendingDialogueInput 自测；保留真实场景预注册作者输入及生产产品断言。B27 评分器内嵌 --self-test 路由、合成 episode/judgment 生成、判定矩阵整体退役，实际判卷与聚合仍保留。test_env 现役 CLI 唯一调用者只需命令、超时与继承 stdio；清除无消费者的注入 env/cwd/stdio capture、缓冲/管道 drain 等分支，保留实际 spawn、进程组/native supervisor、授权、退出和回收契约。同步清理现役脚本/fixture/质量/Provider README 与旧 Node 测试门禁指引；旧 fixture 缓存设计已退役，不恢复测试的测试。
- R01 单基线 freezeBaseline 目前无正式 CLI 消费入口（其既有消费者为已退役的元测试夹具），真实测量登记为 draft。不得以自测复活该路径；等真实 R01/R19 测量明确时按现役素材和统一 owner 重锚，不能用这一缺口扩展本次 B84。产品层过度防御仍需逐真实职责审核，不能将本次有限清理宣称为全仓不可达路径已清空。
- C5 仍待独立旧 schema 迁移验证的最小批准、最新必要集成证据与独立分组提交。当前不新增数据库/worktree、不改作者库、不真实模型/跨平台环境。后续优先收尾，不复跑退役用例、不增加递归门禁。

- 本次实际无库检查：test_env JS 语法、B27 scorer 格式与真实 `mix run --no-start ... --help` 入口、NEXT、质量注册（42 scenarios/1 draft；B94 manifest warning）、Git diff --check 均通过。真实 quality manifest run 7a9a72f0c67d7036 exit0/tree_finalized=true；无新库，作者库主文件 hash 不变，仍唯一主工作树。最新 tracked 全文件删除 167（含 128 个测试文件及前次退役脚本/专属夹具；另有未跟踪元测试已删除），当前未提交；不将删除数当验收标准。

#### C5 最终收口边界（2026-12-06，作者再次强调收尾 B84）

- 停止扩展全仓治理。当前四条最高原则已实际独立提交 `accde257`（AGENTS 与画像约束及确认来源；其他任务 currentFocus 退役保持未暂存）；提交门禁分层已独立提交 `84671597`（lefthook.yml）。两次真实 pre-commit 均通过 staged-diff、frontend-audit 27/27。未绕 Hook、未推送；其他 B84/B94/B27/画像任务混合变更仍在工作树，不整批提交。
- 原 C5 4124/4125 及 5/5 运行时不变量、19/21 完整检查证据保留。剩余唯一已定位的后端失败是独立旧 schema 迁移的资源准入，不是业务断言失败。已实际执行 `MIX_ENV=test mix run --no-start -e`，仅启动 ecto_sqlite3 与 jason 依赖、确认全局 NovelPersistence.Repo 未启动、现有 TestDatabaseResource adapter 可加载，exit 0。当前待补证只需要 **一个**旧 schema 合成库，无需分配或迁移主测试库。
- 最后具体建库批准计划（本次尚未获批准，不执行）：当前主工作树，以既有 test_env 新 run、system canonical temp base `/private/var/folders/vn/ypp7jlgs71352w7tydbk49f00000gn/T` 下的 `ai-novel-test-run.*/work/policy-retirement-*.db` 为唯一受限用途，source synthetic，累计 limit=1；由现有 RetireAgentRunPolicyMigrationTest 的 allocator 先显式分配。外层环境 MIX_ENV=test；命令为 `mix run --no-start -e`，启动依赖（:ecto_sqlite3、:jason），核全局 Repo 未启动，ExUnit.start(autorun: false)，Code.require_file("apps/novel_persistence/test/novel_persistence/retire_agent_run_policy_migration_test.exs")，ExUnit.run()，要求 total=1/failures=0；不运行其他用例或新建测试。归档目录为当前 B84 artifacts 下全新 `c5-policy-migration-20261206`，对话批准须绑定实际命令/路径/数量，一次执行，不自动重试。验证真实旧 schema→现役 schema、保留行/索引/原文/预算、integrity_check 与迁移幂等；外层回执 claims=1、tree_finalized/scope_removed=true，临时目录实际不存在、原作者库 hash 不变。原一库批准已消费，取消的五库及可选 release 额度均不挪用。
- 此后只核当前变更的必要集成证据和真实调用者，分组提交 B84 其余已确认改动、更新任务状态、恢复 B94。Mac 正式 release 缺当前构建/路径隔离实证仍明确缺证，非 Mac 实机延期；B94 Credo 与登记 warning 归 B94，不代签整仓全绿。B27 语义评估脚本出现其他工作会话的新退役改动，不覆盖或纳入 B84 分组。不得把 B84 收尾扩展为全项目过度防御的无界审查。

#### 作者最终裁决：退役独立旧 schema 迁移测点（2026-12-06）

- 作者明确要求「移除这个测点，继续收尾 B84」。删除 `apps/novel_persistence/test/novel_persistence/retire_agent_run_policy_migration_test.exs`，撤销上一节一库补验计划。该专项为历史 schema 升级验证，删除仅代表不再要求此独立测点，不代表迁移断言通过；保留生产迁移及作者数据保护，不改写既有 C5 4124/4125 实测记录。
- 现役源码引用核对仅命中该测试自身，历史证据不改。禁止再申请或创建该测试库，禁止复跑历史测试或以删除测点声称新的全量 PASS。剩余 B84 仅做必要无库复核、分组提交与恢复 B94 排期；其余已延期债务和平台缺证仍明确未验收。

#### 本轮交付收尾（2026-12-06）

- 作者最终裁决已实施：`669deecc` 退役独立旧 schema 迁移测点；`dc1e6262` 统一数据库资源与工程运行生命周期；`63c83f27` 退役递归测试及专属夹具、收敛质量门禁。三个提交均经过实际 pre-commit 检查；未推送。
- 当前无库复核：资源契约 8/8，质量清单检查 42 scenarios / 1 draft / 43 manifests（B94 prepared maintenance manifest 警告归 B94），54 个变更脚本语法检查通过，NEXT 及 Git diff 检查通过。历史 C5 原始实测仍为 4124/4125、运行不变量 5/5、完整门禁 19/21；唯一旧迁移专项未进入业务断言，现按作者裁决退役，不追溯改写为 PASS。未创建数据库、未新建工作树、未重新执行全量有库验收。
- 本轮紧急治理交付退出当前队列。原 B84 独立债务、当前 Mac release 隔离运行证明、Windows/Linux 实机、远端 CI 受信授权通道仍未验收；R01 真实测量及 R19 业务义务不因本次退役而免除。B94 的 Credo / manifest 缺口归 B94，恢复 B94 主线，不再扩展 B84 治理范围。
- C1–C5 当前实施交付状态以本节为准：C1 门禁与规则收敛已交付，C2 所有权机制已交付，C3 单基线与运行生命周期已交付，C4 递归测试及无消费者入口退役已交付，C5 依作者最新裁决关闭本轮交付；不以实施完成代替跨平台或全量验收。

## 变更记录

- 2026-11-14：写回 REV-05/REV-04 独立复核（报告 §16）；REV-04 精确回归和旧逻辑对照通过，关闭；REV-05 正常16/16但helper内部ready断言前清理未登记，受控反例确认后继续开放。并行REV-01第三轮整改记录保留待复核，B84未签收。

- 2026-11-14：完成 REV-01 第三轮整改：PGID 回退与 owned/shared 身份、外部借用 attach/release、onSpawn 早期收尾；scope 74/74，写入报告 §15。REV-02 与既有债务仍开放。

- 2026-11-14：完成 REV-05 测试兜底/屏障与 REV-04 精确发布-退出回归，cleanup 16/16、scope 71/71；写入报告 §14 与本任务状态。REV-01 独立复核缺口（§13.3–13.5）与 REV-02 仍开放。

- 2026-11-14：将 REV-01 第二轮整改独立复核写回报告 §13；独立 scope 70/70，通过真实启动链确认必要PGID缺失/外部借用仍误归档，定向确认新增Node回归早期失败收尾缺口。保留已修进展和其他编号留项；本次只写审查文档，不改实现。

- 2026-11-14：按报告 §11.3 完成 REV-01 第二轮整改：journal v2 增加启动意图、登记与失败闭合；空/损坏/旧格式/未闭合/身份缺失保留现场；scope 回归 70/70。REV-02/05/04 等仍按 §11 承接，B84 未签收。

- 2026-11-14：将第二轮整改后的静态复核写回报告 §11，同步本任务当前状态与历史 checkpoint 层级；REV-01/02继续整改，REV-05补回归失败收尾，保留REV-03/06源码修复和REV-04既有通过证据。本轮仅写文档，未新增功能运行验收。

- 2026-11-14：按作者要求将整改后独立复核写回原报告 §9；REV-04 原竞争已复验，其他五项仍开放；纠正 REV-02 缺 stage_sink 的归因与 B87 登记，交接剩余修复/复验，保留历史实施记录和 macOS-only 边界。本轮仅更新文档。

- 2026-11-14：接入独立实现审查报告，保留 A5 macOS 已验事实并纠正顶部旧摘要；登记六项修复与补证，明确 Windows/Linux 不属本次验收范围，本轮只修改文档。

- 2026-11-08：立项（承接 00f P2-E 剩余 web 慢测试与债务）。
- 2026-11-12：登记验收资产 driver 漂移（aria-label="推理"）与验收脚本规模治理盲区；补 native_ui README 与 novel_e2e README 索引。
- 2026-11-13：B87 R00 核实干净 CI 的质量 parser 前置/集合断言失败，登记可独立执行的测试隔离修复；尚未实施。
- 2026-11-13：按作者指令扩展为全项目测试体系审查；复用既有owner设计运行/fixture/worker/case作用域及迁移顺序，代码实施与运行验收仍开放。
- 2026-11-14：实现A1/A2首批Node manifest与默认工程入口，分离纯规则/IO消费者，完成唯一fixture初始化及失败收口的局部机制验收；其余接入与全项目验收继续开放。
- 2026-11-14：A3 Channel 16模块迁移与日志源头收口完成并通过全量回归（3203 tests/0失败，web 196例62.2秒）；修复两处测试缺陷；已本地提交（未推送），B84、A4/A5仍开放。
- 2026-11-14：A3 Rust单测RAII释放、裸Mix自有库归还、其余runtime测试首批6文件迁移完成；`agent_run_runtime_test` 42 run+3 step残留保留为下一checkpoint；B84、A4/A5仍开放。
- 2026-12-06 外层必要性收敛（B80）：退役无当前无人值守数据库批准通道的独立 Nightly workflow；原全量产品测试仍按任务在作者具体批准的资源中执行，不取消实际集成义务。CI 无库检查与数据库准入、现役桌面打包入口不变。
- 2026-12-06 W3 按 B80 全局裁撤：退役四个替身语义/历史黑名单/CSS 源码字面专属测试并删除 CI 的叙事 CSS 测试调用，混合测试只保留真实产品义务；重复 Prompt 文案与实际任务契约归并。资源进程/数据库准入等独立工程保护仍保留；B80 记录本轮实际无库 12+22+24 测试及局部验证边界，不重开 B84，不代签全量集成。
- 2026-12-06 W3-C：确认接管两套 Web 测试收敛为单一真实前态与测试族，原 handoff 独立负例/时序和传输职责保留；前端旧 schema/候选自造数组测试归并至实际 wire 入口。真实资源 owner 不变；65 项前端局部测试通过，Web 仅编译且 Repo 未启动，未跑 17 个 DB 集成测试。详见 B80。
- 2026-12-06 W3-D/E：测试 Provider 统一现役 canonical RequestIR，退役旧 complete/4、旧工具目录/观察/日志协议与专属替身自测；保留真实产品 fixture 消费，未创建替代框架。增量零警告编译、实际 Gateway 3/3（仅 Agent、无 Repo）、两个 Application 测试模块编译通过，DB 集成及桌面证据未执行，详见 B80。
- 2026-12-06 W4：作者动作统一真实持久化 owner，退役 Channel 非持久化采纳/确认/方向分支及内存幂等账本、行为/轮次镜像，历史回执缺少当前受理版本时不授权重放或重执行。同步退役模拟动作矩阵和镜像测试；24 项纯业务测试实际通过，相关 Web 模块仅编译加载且 Repo 未启动，正式 DB/桌面义务未签。详见 B80、VS-00L §16.10/16.13。


### 2026-12-24 历史桌面验收 profile 残留（只读登记）

由 [P1 第31轮](VS00D-G-GAP-RECONCILIATION.md#p1-governance-round31) 反查实际 Tauri outbox 协议发现：Mac 应用配置 profiles 下仍有787个历史 b26-native profile（854文件，逻辑125635字节，已分配3497984字节，69份未核销 outbox）；dev profile 有41份旧待投递，均带已退役 run_mode；另有少量旧 probe/stage/r03 profile。默认 outbox 无文件，现役 Dev 无作品/会话、未发现运行中的项目原生进程。仅核名称/文件计量及旧字段存在，不读取或记录作者正文。不是容量阻塞，但属于历史隔离资源所有权及待投递证据问题；在确认各 owner、是否有待保留原件/偏好以及明确回收授权前不删或改动。重启不恢复旧数据库或旧自动化验收；R23 以后新隔离 profile 已按轮回收。B84 当前延期状态及其余责任不改。

### 2026-12-24 第二个 Clean 周期：明确历史证据与生成资源体积

只读统计 artifacts 约61GiB、693998文件，前三组分配体积分别约7.854、6.042、3.735GiB。两个 R03/R05-reception 的历史 target 内约886/2040MiB；R05 两组旧 node_modules 合约679MiB、Caches约508MiB。仅目录类别观察，不等于已核可删除或实际可释放空间（APFS、hard link 等可能影响统计）。确需收口时用现有 owner/真实依赖、Git 历史基线及证据保留规则逐个核定，按作者具体授权才回收；不能以删除历史验收原件换 Clean。现役默认测试 LLM 日志落错归属的实际问题独立由 [Clean 第二周期 A1](VS00D-G-GAP-RECONCILIATION.md#clean-closure-cycle2-20261224) 处理。

#### 18:29 作者授权的历史生成资源清理与直接成因

2026-12-24 精确盘点 artifacts 61.39GiB（693696普通文件），Git 跟踪0，Git pack约50.94MiB。历史目录按自身重建性/归属分类：实际含 Contents/Info.plist 的827个原生 bundle 29.492GiB，1235个编译/依赖/缓存根9.321GiB；805个以 com.ai-novel-studio.app 命名的测试数据/profile 不是应用 bundle，不整体删除。授权消息 Sentinel_6a8af1628e5c8191a129d5e0bd5f33f8 仅清理已核定的2062个生成资源目录；逐项核路径、inode、类别、无活动进程/打开文件、无已识别作者DB/偏好/待投递，全部2062回收，失败0。allocated 65,920,262,144→24,245,788,672字节（减少38.81GiB），磁盘实际可用增加39,768,588,288字节（37.04GiB）。证据 manifest/cleanup JSONL/summary 在 artifacts/slice-verify/clean-closure-20261224-01。真实作者库、其他配置、原始日志、源码/WIP及当前构建路径不动。剩余约22.58GiB 仅为待核定保留价值的资料，不宣称全有价值。只读SHA256核到≥64KiB文件的完全重复候选4.674GiB（3081组），未获得进一步删除批准，未修改残余。

直接历史根因：b87-r05-reception-20261120/commit-preview/backend-core-01/prepare.py 实际第129–151行用 checkout-index 创建完整临时候选 checkout；同批 cache-preparation.json 记录复制34个依赖目录并为候选 checkout 指定独立 _build/test 路径。历史真实原生运行另外持续复制 .app 和临时 home/profile；发现54棵嵌套 artifacts 子树（快照又带走先前验收产物），源码、工具、截图、原始传输等反复保留，且未把临时运行环境与必要证据分离。这是历史实际执行路径，不是根据文件名猜测。旧大规模验收/候选构造器已退役，不复活；现有唯一主工作树/依赖构建入口是现役。新的直接发现：test 默认 LLMLog 落入无 owner 共享目录已由1c9816ad修正；现 dev 启动脚本和临时导出的 owner 风险按当前具体入口修复。作者18:30明确“不能老是创建而不回收，或者已有但是还建新的”，在原 AGENTS 与 quality-gates 既有资源规则中明确覆盖所有文件资源、拒绝无归属占用、证据最小化、禁止递归复制，而非建立新资源管理框架。

18:37 作者明确同意第二批 SHA256 精确重复证据清理（Sentinel_63052a94ace08191b3fd02be3a2cbeeb）：4711个文件同一保留原件复核、全部移除、canonical_missing=0，目录分配量再减少2.43GiB，实测可用空间增加2590162944字节。18:42 作者指出 Git 可 checkout 历史，无需任何源码副本：39个候选基线仍为HEAD祖先、selected.patch SHA核对、候选tree对象存在；实际103787个现存源码文件与Git blob/mode逐一一致，39个旧 novel-studio.pen 文件原本缺失，未重造。按其裁决移除上述可重建源码文件，非源码证据未被此操作删除；再减1788461056字节、实际可用增加1857196032字节。三个步骤相互独立，全部明确终结。

18:43 作者进一步确定整个 artifacts 目录都应删除，不因旧 patch/manifest 默认保留。该目录无 Git 跟踪文件、非当前产品依赖。归档证据历史路径均按作者裁决清除，不再视作可访问；不新建备份。当前项目 Git和 priv/ 数据不属于该清理对象。根因治理见本任务上述直接证据及实际入口修复，不回到旧候选 checkout 构建体系。持续验证只留当前必要的最小结果及真实 Git 身份；不能用复制旧环境或保留完整临时目录证明已回收。

18:44 整目录删除已核证成功，累计实际释放59.84GiB（64,256,528,384字节），当前可用222.90GiB；artifacts 已不存在，不另作备份。Git、源码和开发/归档库全部保持，单一主工作树。现役防复发验证：706后端/170前端、严格架构编译与构建通过；真实普通 Vite 成功在已指定端口启动，同端口第二次调用被拒且原 owner存活、退出无残留；已核定旧共享日志/导出文件在完整回归前后内容、mtime（导出）均不变，测试不再擅自创建共享输出。旧 artifacts 不再作为当前可重放依据，今后按实际任务使用可复用构建和最小临时 owner，结束回收；不自动重建该目录来补齐历史引用。


### 2026-12-24 61GiB 泄露根因追踪与现役断链

作者明确：删除仅是止血，继续追踪创建、放大、归档和退出链路，修复生成根源，非另做研发任务。

1. **创建链**（历史实际证据）：此前核实的 R05 临时 `prepare.py` 使用 `git checkout-index --all --prefix` 创建整份源码候选，另复制34个依赖目录并配置独立构建缓存。该操作并非普通 Git worktree，因此单独限制 worktree 数不能阻断。另从历史 Git `2103d8629^` 直接核实 `scripts/tauri_slice_verify.sh:340–360` 为每批新建验收/日志/home目录，`788–799` 从构建目标递归复制整个真实 .app 并以时间戳 `b26-native-` 设置独立 profile；`scripts/release_app_lifecycle_check.sh:124–145` 每代也复制整包并创建独立 HOME/profile。 `scripts/probe_run.sh:31–45` 另使用独立构建路径和时间戳日志目录。实盘827个真实包29.492GiB、1235个构建/缓存目录9.321GiB、39个候选源码checkout，绝非作品数据体量。
2. **放大与不回收链**：历史 `scripts/lib/artifact_history.sh` 由 `6c55c05d3` 引入，固定输出重复运行时实际调用 `mv "$dir" "$root/.history/<name>-<stamp>-<pid>"`，只移动整份目录，不释放其中包/依赖/缓存；新目录随后再建。另一分支拒绝已存在目录、要求每批创建新路径且视旧批次不可变。历史 `tauri_slice_verify.sh:519–557` EXIT 只收进程、配置和外层DB，未回收整包/home等证据名下的消费性资源；release lifecycle 同样只收进程并保留 generation 目录。实盘发现54棵嵌套 artifacts 子树，说明另有历史整树复制导致以往输出反复进入新快照；该临时复制器原件已按作者要求删除，不能进一步反推每一层具体脚本或逐文件体积归因。**根因是把运行环境当证据，重建式隔离与永不释放的归档政策组合，产生反复复制和累积；不是 SQLite 或真实小说数据异常。**
3. **现役断链与验证**：旧 runner、probe、archive 等生成入口已在 `2103d8629` 退役，当前 scripts/.github/apps/frontend 原生源码无上述 checkout-index、递归 app copy 或归档调用。项目实际规则仍存在冲突：AGENTS SSOT 表、vertical-slice、scenario-acceptance、acceptance README/blueprint 与 tasks README 仍要求写仓库 artifacts、恢复已删 runner/manifest 或默认长期保留失败原件，已由 `ec1c5c48` 统一纠正。现役日志/导出无 owner 默认写入、端口自动重复起服务此前已实修 `1c9816ad`、`b73177d9`、`f6f18dea`。同类仍现役的真实 sidecar 解包路径原先刻意保留失败 staging，且删除错误被忽略；`29b3f39a` 改为既有同版本 staging 即时回收、成功前在 staging 写 marker 并核 bin，再替换正式目录，失败合并报告原错误与回收错误。保留真实借用/正式安装资源，不增加资源管理框架。
4. **验证**：用唯一既有 Rust target 执行 `cargo test --lib --offline` 连续两次26/26；实际 tar 坏包、解包成功但缺 executable、有效包三条路径，前两条无 stage/正式半成品、第三条 marker 与 bin 正常且 stage 不存在，退出后临时目录净新增0。第二次复用已有构建，Cargo 0.11s 即进入测试；无新 DB/工作树/模型调用/验收目录，原 Dev inode137943539、SHA256 221bb5612d46edf2948b464dd1ab8eebf48ae91332aa40fb80bf4da1769da0ce 相同，artifacts 不存在，Git clean。全局 cargo fmt 原有格式差异（lib 3 行差异和 process_owner 260 行差异）经同 rustfmt 比较 HEAD 与变更后完全一致，无新格式差异；不把既有格式债务说成通过。未执行跨平台打包GUI验收；当前验证只签直接安装与退出契约，不代签 SU04 全部义务。
5. **明确边界**：GitHub Actions release 的 artifacts 仅为远端短生命 runner 正式发布文件交接，不是这61GiB本地根因，不改发布机制。Mac 应用支持目录仍有787个历史 `b26-native-` profile（3,497,984已分配文件字节），与旧时间戳 profile 创造链对应；不是本次已删除仓库目录，含此前发现的历史 outbox 等，未动。当前默认 dev profile 固定，旧时间戳生成函数已离开现役入口。若需处置历史应用支持目录另按明确归属/授权，不以它几MiB冒称61GiB仍在。尚未验证未来任意 Agent 自行执行外部脚本是否一定遵守约束；以现役入口不再生成、每次实际退出核查为判据，不通过重建一份61GiB旧环境证明修复。


#### 19:00 现役构建机制保障核定（待实施）

作者追问“这是原则，现在有什么机制保障”。现有实际机制：`dev.sh` 直接从当前主工作树运行 Mix/Phoenix 与 Tauri dev/Vite，默认增量编译；端口准入与 strictPort 禁止重复启动/换端口，已有退出 owner 负责进程树/临时配置，sidecar 安装失败 staging 已修。**尚无完整构建资源机械闭环**：当前脚本继承 `MIX_BUILD_PATH` / `CARGO_TARGET_DIR` 等覆盖变量（实际本机未设置，但入口不限制），没有阻止重复建构建路径、复制目录、反复打包的机械准入；旧生产者退役与规则纠正不是全局执行限制。另有独立新鲜度缺口：`tauri.conf.json` beforeBuildCommand 只跑 pnpm build；CI 显式构建 sidecar 后再打包，本地直接 tauri build 无对应后端刷新保证；`ensure_sidecar_installed` 仅依版本目录 + marker/bin 判断安装可复用，实际 Cargo/应用版本 0.1.0 在研发期多次代码变更不变，同版本不同内容的包可能错用已安装旧后端（源码条件已证，未声称已在打包窗口复现）。下一步在原构建/启动/打包入口查重并收拢真实构建所有权、限定默认有效构建路径、以实际构建内容而非版本号识别 sidecar、按需打包并回收临时资源；不增加平行运行框架，不声称任意外部命令已被项目规则硬限制。未执行打包、未新建库或工作树。


### 2026-12-24 构建准入、任务证据与正式发布收口

作者裁决：保留 artifacts 机制，以任务生命周期为界、跨轮复用有效证据、任务完成清理非必要项；本地不正式打包，仅正式版本 Tag 触发 CI（不新增手动打包）；安装/冷启专项允许下载 CI 发布件，核证后回收。19:37 同意实施，无新 DB、工作树、本地打包。

- **入口和归属** `f684ed71`：原生 Mix/Cargo/Vite 增量编译；resources.py check 接入真实 dev/beforeDev、提交前，根 Mix project 直接拒绝另建路径覆盖。由已跟踪任务文档名定位唯一证据目录，open 重复复用、finish 在 owner 停写后按原任务登记保留理由保留指定文件、回收其余并核剩余集合；无新台账/manifest。直接验证复用同目录，混入 target、越界保留项被拒，指定保留及最终回收通过。真实 dev/beforeDev 的 CARGO_TARGET_DIR 覆盖 exit65，根 Mix 的 MIX_BUILD_PATH 覆盖拒绝且目录未生成。仅正式执行入口机制，不保证拦截任意外部 shell 或伪装字节。
- **正式版本 CI** `83708a49`：维持 v* Tag push，Tauri beforeBuildCommand 唯一调用 build_sidecar.sh 核 CI 事件及 Tag/HEAD 匹配，原子暂存后端，再构建前端；移除重复 CI sidecar 步骤。基础配置无发布包资源，正式 CI 合并 release overlay，删普通 CI Cargo 的空包占位；发布件在 release-output 独立交接，上传中间件有效期1天，Release 发布 SHA256SUMS。本地直接打包入口 exit65，原 archive inode/hash/mtime 未变。YAML/JSON/shell 语法通过。未推 Tag/实际触发 CI、未验证跨平台发布和安装；既有 release pre-check 明示 NOVEL_DB_PATH 准入尚未解除，正式发布前按批准资源完成，不绕门禁。
- **安装与所有权** `b6de9a23`：实际 bundled archive SHA256 写入原 marker（sha2 0.10.9 原锁文件已有，未新增算法或新版本），每 profile 固定 runtime/sidecar 和 staging；同内容完整时复用、相同版本不同内容替换、坏包失败不启动旧包，stage 回收。端口准入前移到 DB/安装/日志副作用之前；应用数据根 OS 文件锁与 OwnedProcess 生命周期绑定，实际进程退出才释放，固定 lock 文件非按轮生成。std File::try_lock 需 Rust MSRV 1.89（现有 Mac 1.95、CI stable）；无新管理框架。Rust27/27两次：坏包、缺 bin、有效包、同内容复用、同版本改内容替换、有旧安装时坏包失败、OS锁竞争和退出再获取通过。Tiny tar 为实际安装逻辑素材，不构建正式应用包。旧外部作者数据根 runtime/sidecar-0.1.0 未动，按新契约仅正式 CI 下载运行才会建固定安装位置；旧历史目录另行核定，非本次项目输出。
- **真实验证/回收**：Mix706/706（15+64+29+129+44+57+329+39）、前端170/170、Rust27/27，格式/类型/lint/Vite build/严格编译/架构检查通过；全局 cargo fmt 原历史差异与基线一致，无新格式差异。实际无本地 sidecar 包时 cargo test、真实 Mac dev.sh 启动 Phoenix4657/Vite5768/debug app PID65195（cargo run），重复 dev.sh exit65、原 owner 在，TERM退出143且4657/4658/5768/5769、临时 overlay 收口。旧本地四个仅打包生成输出 debug/release bundle、_build/prod/rel/sidecar、resources/sidecar.tar.gz，Git未跟踪、无打开文件、无已识别作者库/偏好/密钥数据，回收165593088 allocated bytes（157.9MiB）；保留 canonical dev binary/target/_build/依赖。无新库/worktree/正式包/模型调用，artifacts 验证目录收回；Dev inode137943539/SHA221bb5612d46edf2948b464dd1ab8eebf48ae91332aa40fb80bf4da1769da0ce、共享模型日志 SHA3e37fe9d900d6a8b07a7e1d7efc4704298ca29faa356d96f0031432e811ee6db 均不变。规范 commit `636202c8`。本专项本地直接验证完成，不代签真实 CI/跨平台安装。Clean 须作者明确结束。


### 2026-12-24 项目目录反查：隐藏资源及现役增长点（只读核定）

作者要求整体分析目录结构，确认有无类似泄露。当前 HEAD 47151a76，单主工作树、artifacts 不存在、工程目录 du 7612292KiB（约7.26GiB，分配量而非实际可释放量）。实际分类：
- **已核过时生成物候选 1.36293GiB 分配量**：CI-only 后本地 `frontend/src-tauri/target/release` 1173966848 bytes（1119.58MiB）；旧 `target/debug/sidecar`、`target/debug/sidecar.tar.gz` 与 `target/process-owner` 合40947712（39.05MiB），既有 dev 已证明无归属 release archive 可启动；8 个非标准 Mix 环境 `_build/{test_lead,test_fixtests,codegen_author_visible,test_fixsession,dev_fixcontract,test_dogfood,test_probe,test_fixcontract}` 210530304（200.78MiB），最后目录活动10/24–11/08，无现役代码/配置引用，当前已禁止路径覆盖；根 `target` 24424448（23.29MiB），独立旧 spike `spikes/fts_chinese_search` 13565952（12.94MiB，仅依赖与编译缓存，tracked 源码已退役）。不把现役 _build/dev/test、deps、node_modules、target/debug 整体纳入回收范围。删除前需按精确根、链接边界和使用者再核；本次只读未删。
- **发现与61GiB相同的遗留复制链**：根 target/mutation-workers 有10 run、60 worker、934个实际 mjs 常规文件仅147种内容，83重复组、重复逻辑字节15197237；本树44328 symlink、42132 dangling、27个真目录名 artifacts。根 target 全树50051 symlink、47528 dangling、30个真实嵌套 artifacts、1044常规文件。链接分别指向原仓库 artifacts 25733、scripts 16529，以及 priv、frontend、_build、deps、.env 等现役资源；禁止跟随链接扫描/删除，必须只回收链接本身。主遗留脚本/质量体系已在2103d8629等退役，无现役调用者；历史 runner 属可能外部工具，未确认具体外部生产器身份，不虚构。最后旧路径活动 root 12/14，worker 主要11月；.metrics 12/14仍有旧 runner 分析结果。旧外部工具目标根须按现役资源 guard 再划界，不能只禁根 artifacts。
- **现役重复构建输出**：Rust target/debug约5.09GiB，deps约3.96GiB、incremental约0.72GiB；实盘当前 `libapp_lib.a` 在 debug/ 与 debug/deps/ 各282443776 allocated bytes、独立 inode，合538.70MiB。Cargo.toml 声明 staticlib/cdylib/rlib，桌面 main.rs 唯一入口消费 rlib，正式 CI 目标均为 macOS/Linux/Windows；移动端入口注解为当前无消费者的模板残留。建议先核并收敛 crate type 后普通 debug 编译/测试复验，再清理失去用途的 staticlib/cdylib 和旧 cache，勿盲删全量当前 cache；APFS 实际释放不能从 st_blocks 直接担保。
- **现役持续增长**：log 合约341MiB，LLM 83文件349488383逻辑字节（约333.3MiB，dev 246048856、stage 16173330、b54隔离探针7231184、其余根日志），最大单日74304161字节（约70.9MiB）。LLMLog/LogEmit 每日 append 完整请求响应及业务 JSONL，没有保留期限/容量回收机制；本地测试的无 owner 默认写入已于1c9816ad修复，不等于真实运行日志的有界保留。历史 apps/novel_common/log 17549060逻辑字节/23文件，旧日志落入子应用的根探测在11-08修正，当前无消费者；tmp 下 R19 旧日志、截图、导出及 app 子 tmp/cover、root crash.dump、.metrics 等残留也不属于构建缓存，需分类且不任意删除实际诊断原件。当前系统 TMPDIR 和 /tmp 未发现 project 前缀临时目录，根/子 log/tmp 文件按同尺寸 SHA 核0组精确重复，不能仅凭体积判重复。priv/archive 97MiB为作者本日明确归档，真实作者/历史资料保护；.agents/.claude 等工具设置/skills非项目构建废物，不能盲删。
- **下一步建议**：先对上述1.36GiB已核过时生成物精确回收且复验实际开发，再处理静态库输出必要性、补齐根 target/替代构建路径实际准入与旧工具退出链。日志独立按工程诊断与正式运行需求核定有界策略，保护作者内容及有效诊断，不因容量强删。尚未实施本轮清理或代码改变；不切研发主线。


#### 20:00 作者确认后的集中治理：旧资源与桌面编译输出

作者同意只治理上述14个明确旧生成根及无消费者的Rust库输出，日志保留策略不在本轮。继续按 Clean 收敛目标。
- 逐根核路径/inode、Git 未跟踪、目录根非 symlink、实际无打开文件、实际常规文件无已识别作者DB/密钥/偏好；递归只 lstat，Python 安全 rmtree 不跟随链接。14根分配1463435264 bytes（1.36GiB），2410真实目录、19677普通文件、50098 symlink。逐原根回收全部，df 实际可用增加1407086592 bytes（1.31GiB）；Dev、六份历史归档文件、共享原始 LLM 日志 8个受保护文件 inode/大小/SHA完全一致。没有删链接指向的实际项目数据，canonical dev/test/target/debug/deps/node_modules 保留。
- `3ec05e2f`：原 `resources.py check` 在开发/提交入口补上已证非现役布局（根 target、八类非标准 Mix env、旧 spike、debug sidecar/归属 helper、本地 release target）；原生根 Mix 拒绝非 dev/test/prod 环境；不自动归档、不阻拦合法 CI Tag release。实际创建空目录反例仅验证准入（无复制），root target、test_leak_probe、本地 release 均 exit65，直接 Mix 非标准环境明确拒绝且目录未创建，反例立即回收；不声明任意外部 shell 或系统级写入均已阻断。
- `f4d541d3`：当前唯一桌面 main.rs 消费 rlib，CI 仅桌面，移除 staticlib/cdylib 及无现役移动消费者的入口注解。Rust 27/27通过，旧四个 app .a/.dylib inode/mtime/size 无变、未打开且未跟踪，精确回收565829632分配字节（539.6MiB），df 实际可用增282886144 bytes（269.8MiB，APFS账面不等于实际释放）。保留当前 rlib 与 app。实际 dev.sh 无本地 sidecar 包启动 PID66916、Phoenix4657/Vite5768真实监听、二次完整入口拒绝65，TERM退出143，所有本轮端口/overlay回收；实际重编仅 app+rlib，四类废弃库未再生成，无本地包/旧路径再生。Dev/LLM 日志 SHA不变。
- 本轮 Mix严格编译/格式/arch 无环、706/706全量与 Rust27/27通过；前端代码未变，沿用上一轮170项及本轮真实开发启动，不冒称再次运行前端套件。全部生成回收验证结束项目du5905872KiB（约5.63GiB），上轮7612292KiB（约7.26GiB），两批操作df合计实增1689972736 bytes（约1.57GiB），只记录实际观测非承诺固定释放。无新DB/worktree/正式包/模型调用、artifacts 不存在、Git干净；CI 未触发。现役诊断日志增长问题留后续方案，不清理日志，不切研发主线。


#### 20:05 作者质疑剩余5.63GiB：继续核定 Cargo 实际产出/硬链接

只读计量 debug/deps 626304 个常规文件名，其中624573 .o；按 dev/inode 去重仅7214个 inode、分配4184469504 bytes（约3.90GiB），.o 5483 inode 分配2388606976 bytes。最大同 inode 921 个 deps 路径（st_nlink 923，mtime 2026-04-27），按单个文件分配量累加207809720320 bytes（约193.54GiB，并非实占，也不是保留硬链接迁移所需）。大量路径是跨月历史旧增量对象；另 incremental 约935211008 bytes。当前真实测试 Cargo JSON 图347个 compiler-artifact，346 fresh/app一次重编（同原路径、无打包）；deps 选中575个实际产物，分配801705984 bytes（约764.6MiB），开发与测试其他真实差异尚不能用未选中集合一概认定无用。当前 Mac resolve 295 packages。Cargo.toml 无 profile 调整、相关环境覆盖未设置，debug完整符号与增量默认。llvm-size 实查当前依赖 libtauri 45.7%、tauri_utils 39.0%、objc2_foundation 25.1%、objc2_app_kit 20.1%、regex_automata 36.0% 的文件逻辑体积仅 __debug* sections（未计 Apple 加速表）；非代码逻辑通过减少第三方符号与长期增量对象可降体积。建议采用现有 Cargo profile：应用保留行表级调试、依赖关闭完整符号、关闭增量对象缓存（Cargo 未变依赖 fingerprint 复用依然有效），经作者确认一次性清除唯一现有 target 的历史污染，并原位置离线重建及重复实际 dev/测试核对，测真正所需基线，不创建平行编译环境、不包装正式应用。本次未删当前 cache、未改 profile；目标与待批准范围明确。


#### 20:09 作者批准原路径清理重建及正常产物判据

作者批准调整 Cargo profile 与一次性清理重建；并明确 target 相当于 Spring Boot 的构建目录，只要是正常现役构建产物就可接受，不为压缩数字而清理正常缓存。 `2fb39e88` 在原 Cargo.toml 使用 dev debug line-tables-only、incremental=false、依赖 debug=false；test 默认继承 dev。正常 Cargo fingerprint/依赖复用不变，不新建构建路径/资源管理框架。
- 原 target 5154832384 allocated bytes、633814 常规文件名；项目6063288320。实际核 scope Git未跟踪、无打开文件、无作者数据型常规文件、目标非 symlink，唯一原位 `cargo clean --offline` 回收实际5073907712 bytes；保留 Cargo 全局下载源、其他缓存和资料，不备份旧 target。离线冷编 `cargo test --lib --locked --offline` 15.31 秒、27/27，target857051136 bytes。
- 真实 `dev.sh` 两轮实际 app PID68614/68821，Phoenix/Vite+Tauri debug，首次 dev 编译1.78s，第二次无编译0.11s；两轮实际 ready 5.80/3.82s，均正常 TERM 退出、端口/overlay 回收。首次后 target975093760 bytes，重复后完全相同；2944个常规文件/2944不同 inode，deps906文件名/906 inode，.o 27个，incremental 0；之前 deps626304路径/624573 .o/7214 inode，异常硬链接不再出现。第二次 app 文件 inode/mtime 有变，Cargo 明确未重新编译且体积/文件数量无增长（不把复制/签名之类未进一步确认的机制说成编译）。普通 dev/test 切换时第一次 test --no-run 346/347 fresh、app 0.92s，target975708160 bytes；第二次347/347 fresh、0.12s、同体积和文件数。llvm-size 实证新 tauri、tauri_utils、objc2_foundation 样本 __debug* bytes 均0；应用保留行表、无本地打包。实际磁盘可用从240760737792至244964003840，增加4203266048 bytes（约3.91GiB），项目现1884131328 bytes（约1.75GiB）；正常 target975708160 bytes（约0.91GiB）应保留，不再周期性清仓或要求任意体积达标。
- Dev 库/模型日志指纹保持，artifacts不存在、无新库/worktree/正式包/模型调用，未改变业务代码，之前近期后端706及前端170证据仍适用，本轮没有重复跑不相关回归。Clean 仍须由作者明确结束；日志增长策略留为单独设计。


#### 20:14 再核项目体量（剔除正常构建后的真实增长）

项目1884983296 allocated bytes，正常 Rust target 975708160，剩909275136；现役 frontend/node_modules 225054720（359 package 目录，直接生产依赖均有实际 import，dev 工具/类型定义有现役构建职责）；Mix _build 72048640/deps 22192128；Git64475136（50.94MiB packs，不重写历史）；用户明确归档 priv 101875712；项目 log357482496；Git tracked 实际逻辑总18948449 bytes/980文件，其中后端生产41516行/1484777bytes、前端生产17114行/544903bytes、Rust生产+测试2585行/98181bytes、后端/前端测试共42727行、docs+tasks约14MB。这些不是61GiB级代码体量问题；正常构建与依赖保留。

**日志实证**：LLM 83 JSONL 共349488383逻辑字节，0–6日89077069、7–13日121801612、14–29日119438440、30+日19171262。仅统计长度与 hash、无输出作者文本：最大5个 JSONL 1228请求，日志241227952 bytes、request body236856739（98.2%）、response body3656549；message对象串行化总206163485、同文件内完全相同消息 hash 的后续重复累计198867632（占五文件约82%及 message 约96.5%）。这是实际每请求完整上下文的诊断存储冗余，不是改变模型请求或删除上下文的理由。真实 gzip level6 流式内存试算，不生成文件：LLM 349488383→72494184（20.74%），app7715474→542422（7.03%）；已结束日期总356603483→72948040，理论逻辑降283655443 bytes（270.5MiB），尚未压缩/删除真实日志。当前每日文件按本地日期 append，未见容量/时限回收；生产业务无直接 log reader，过去诊断使用原始 JSONL，压缩应保持逐字还原并提供正常读取方式，不能重建丢失证据。novel_telemetry README 仍宣称未配置时 fallback，实际1c9816ad已禁用；后续 log 设计同时校正。建议用现有日志职责实现已封闭日志无损压缩与实际生命周期边界，不新增内容寻址去重存储或平行日志系统；是否以及如何过期保留完整日志待作者裁决。旧历史嵌套日志/原材料和作者归档库未改动。


#### 20:29 作者裁决：历史应用日志直接清理，长期策略延期

作者明确日志由应用运行留下，不依研发任务生命周期；任务证据归 artifacts。研发尾声才考虑滚动/压缩/保留策略；当前全部历史运行日志不反映现役状态，直接删除、不归档。实际核 Git未跟踪、无应用运行进程/四端口监听、无打开日志文件，精确回收项目 log 137 JSONL（357482496 allocated bytes）、旧子应用 log 23 JSONL（17596416）、tmp R19 中明确属于 backend/desktop/LLM 运行日志17文件（2699264），共177文件377778176分配字节，实际可用增377913344 bytes（约360.4MiB）。空日志目录按需回收，今后由真实运行配置正常生成。不删除 R19 test logs、截图、导出或其他证据；14个受保护数据/资料 inode、大小、SHA 完全一致。项目当前 allocated1507360768 bytes（约1.40GiB），正常 Rust target/依赖保留。无新库/worktree/包/模型调用，未实现日志压缩/自动删除，未改实际日志协议；明确修正根规范的日志归属和 telemetry README 的旧 fallback 陈述。Clean 未由作者明确结束。


<a id="bug-031"></a>

- [x] **BUG-031** LLM 日志目录创建失败时缺少关联失败证据（原初判影响模型执行结果，后经复核修正）。2026-12-24 第五周期发现，经作者21:05明确 Clean 只退役旧架构、21:08要求研发缺陷登记后留本任务正常研发阶段处理。源码核定：SSEStream.Result.log_stream_result 同步执行 LLMLog.record；LLMLog.write_line 的 File.mkdir_p! 位于 File.write 错误处理之外。在目录路径被占用、无权限或磁盘资源故障时可能抛异常并影响已经返回的模型结果；LogEmit 已有与业务结果隔离的非 bang 边界作为现役参考。未在真实模型调用中注入故障。后续以真实 owned 临时目录冲突的直接日志回归及实际 adapter 已成功响应不被改判为验收；不新增日志框架或提前做滚动保留，符合作者日志长期治理延期裁决。

2026-12-24 22:13 研发主线恢复：复查现役 `SSEStream.Result.log_stream_result` 已捕获日志回调异常，所有实际 provider 记录均沿该回调，因此原“导致成功模型结果改判”推断未证实；真正缺陷是目录创建 bang 异常被外层捕获后没有关联失败证据。LLMLog 复用已有 write_failed/LogEmit 边界处理 mkdir 与 append 的失败，不新增日志机制。真实临时路径由普通文件占用时，记录 API 返回 :ok，文件原字节未变，应用 JSONL 中写入 llm_log.append.error 及真实 call/run refs。定向 LLMLog 9/9、Provider HTTP 28/28；没有调用实际外部模型。测试资源收回，Dev 不变。保留日志长期治理延期，不新增轮转。本缺陷限域修复完成。

# B92 · 章级用例及后续接写

[总任务](../B92-creative-capability-effectiveness-audit.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

与总任务的对应场景共同核对。整体范围及历史结论见总任务。

<a name="chapter-use-case-convergence"></a>

## 25. 章级创作用例与 Application API 收敛（2026-12-23）

**状态：doing。方向及工作设计随稿跨轮回读已获作者确认，首个纵切进入实现；真实验收仍开放。** 以 [VS-00M 章级创作用例](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#章级创作用例的-application-抽象2026-12-23-作者确认方向) 为唯一契约，B93 位置职责、B28 正文章级修订与 P1/CP5 连续创作验收按原任务保持。不得将本项当成 B102 通用能力注册/模型能力实验，或另开并行架构。下一章建议与内部工作设计的分工见[正常接续](#next-chapter-suggestion)。

### 25.1 本轮实际证据和归因

Mac 主线 `0f6b744e`，已只读核对《神仙》的 1 个真实会话、29 个 Agent run、106 次 DeepSeek Flash HTTP 200 请求、91 次工具调用。所有 106 次请求含 propose_outline；实际该工具 0 次，propose_prose 19 次；只有一次 outline facet 读取且只有缺席的全书大纲结果。主创可在普通对话中给出三场的章设计，后续整章交稿未有实际章设计候选，两章各有一条已采纳正文场。作者要求整章写完，不希望自行指导场的底层组织；三场底线是本作品作者决定，不是平台 KPI。作者后续要求按设计补足；结构提案 8 次、5 次 invalid_structure_ref（local 引用错误）。另有 prose_position_required，不能由此宣称已有后章禁止重写前章。原件保持在既有作品会话、`log/llm-calls/dev/2026-12-23.jsonl` 的原始模型调用与工具回执，不复制工作库、作者内容或建立新日志索引。请求 thinking disabled，无隐藏思维证据；不推定模型为什么不选工具。

现役源码可独立证实的契约断点：OutlineTool.prepare/OutlineProposal 的 designs 要真实章或与结构候选组合，纯设计不建位，AgentTools.outline_result 只交付 outline artifact；ProseCreationTool.prepare 已组合 StructureProposal 与章目标，reserved_chapter 仅接受 structure candidate；ProseTool.trial/reuse_draft 具有当次内部试写回执，章设计没有同类可消费的内部准备路径。ProseRepository 整章替换和多场正式正文的结构保留仍需按 B28 的现役目标重新核定，不能以文学场景数量或旧测试断言代替。以上是应用表达和组合边界差异，尚无 A/B 证据说该差异是模型不调用大纲的唯一原因。

### 25.2 纵切计划与七问

| 次序 | 要落实的业务能力 | 完成判据 |
|---|---|---|
| 1 | 根据已确认业务用例，核对现目标解析、设计值、内部稿回执和实际声明的全部生产/消费点；确定工作设计的生命周期及精确输入/输出字段；复用 B93 位置与 Outline 领域语义。 | 同一业务目标语义在新章、已有空章、已有正文中不重复建模；读证不授写权；不新建持久工作设计实体，不恢复固定流程。 |
| 2 | 使章准备与交稿真正可以组合：按需准备临时设计，由真实版本/回执供主 Agent 引用；现 prose 直接交稿、内部试写、正式和候选改稿均合法。 | 章设计与实际所交稿件同源可追溯；位置变化、作者改意、过期依据沿原机制重新核定；无独立目录/场管理步骤要求；正文确认不暗中确认规划。 |
| 3 | 同批核原有稿箱、设计回查、读者、手改/选段及采纳投影；如存在具体消费者缺失，修原同源入口，移除被替代路径而非增加兼容机制。 | 实际作者可读整章、核设计、修局部并采纳；未确认内容不入正式作品，既有真实正文版本和未改内容保持。 |
| 4 | 真实 Mac Tauri 验收：在授权的隔离样本使用普通作者委托，先试开篇、续章、作者反馈；反例为只改一句/改变拟写章/已采纳多场章的范围约束。 | 明确区分实际应用受理效果、作者返工缘由、模型文学产出；不以字数、场数、调用率、测试数或 Token 当效益。与 CP5 原验收合用真实证据，不代签未验证项。 |

七问：Contract=VS-00M §14.4 新增章级用例、VS-00C 目标绑定、VS-00J 结构、B28 正文修订；Invariant=目标/版本/来源真实、设计态独立于事实、作者许可与正式写入分离、无隐式拆场或覆盖；Boundary=AgentTools 适配、Application 用例组合、Domain 目标与设计/正文值、Persistence 现役事务与同源投影，Web/UI 使用原入口；Consumer=实际桌面作者与主 Agent；Proof=现有直接产品测试及真实调用→回执→稿件→正式读取，不增加检查测试的测试；Acceptance Driver=原 Mac Tauri 主输入、真实模型、本次授权隔离样本、原采纳和阅读，不在产品新增测试钩；Exploration=read_archive/read_chapter/现 pending 与会话实际供给，真实选择和版本复核，最小事实底座。建新库、工作树必须另行明确授权；不可拿真实作者作品作写入测试。完成/失败均按项目约束收尾。

**反对方案再审**：仅加提示词不解决实际目标和设计消费的契约差异；单独新建写作 Agent 又恢复旧编排；强制先规划每一章会增加返工并压缩 Agent 自主性；将文学场拆成数据库场或固定三场判定质量会混淆创作意图。保留有效旧语义、优先复用现有能力，以首个真实纵切证伪收益。若无证据证明增加准备入口对实际创作有价值，收敛或撤除该入口，不维护平行 API。

与原 CP5 的关系：本项根据作者最新真实创作反馈优先做设计及具体实现核定，CP5 原 B67/C2F 未验事项继续由原任务承接，不降门槛、不标已完。**2026-12-23 作者确认工作设计随稿保留并可跨轮回读，不自动入正式章纲。** 已进入首个实现：Application.ChapterWork 组织目标、现有 Outline 设计值、真实材料与工作设计回执；原 OutlineTool/ProseTool/AgentTools 适配不另建运行流程，ProseCreation 使用同源章目标，AdoptionRepository 复用实际交付记录回查已采纳稿件，ReadingProjectionService 独立历史读面不作为正式材料。下一步验证首稿未采纳、实际采纳及历史设计回读、跨轮续写和真实原生作者协作；尚不得标真实验收通过。

**本轮局部验证（2026-12-23）**：Mac 严格编译、全仓 Elixir 格式检查、compile-connected 循环检查、现架构检查均通过；使用 mix run --no-start 执行完整 Domain 与结构/取材相关直接产品测试，共 73 项通过，未启动 Repo 或应用。新增加的 AdoptionService 集成反例（真实工具链准备 → 交稿 → 采纳 → 历史设计回读、正式章纲不被自动写入）已经编写，尚未运行。正式产品验收按原 Tauri 入口，以普通作者口吻验证一次整章创作和跨轮设计回查，不使用真实作者作品作为写入样本。须获本轮独立 1 个空白 SQLite 测试资源授权，禁止自动复制或改写常驻 dev 库，结束回收数据库及同源附属文件；本轮未新建数据库/工作树或启动模型。仅现主工作树。

### 25.3 首个纵切真实 Mac 验收（2026-12-23）

**结果：新章工作设计 → 整章交稿 → 作者采纳 → 新会话历史设计与正式正文回读，真实桌面已跑通。** 作者明确授权一份空白 SQLite（只含合成作品），未复制/打开常驻 dev 作品库作写入测试。实际 Tauri 原生窗口，隔离端口 4658/5769 与 profile；首次 Vite dev 窗口空白，改用真实前端静态构建的 preview 供同一原生 WebView 使用，不以浏览器或后端脚本代签。实际模型 Splash local/Q5-PLE8，tool_choice=auto；不做模型横评或强制指定工具。

- 初版 12f31db9 的真实委托首轮共 4 次 propose_outline 工作设计尝试被拒绝（2 次 invalid_outline_structure、2 次 invalid_tool_arguments），实际参数混入正式候选 title、缺 used_materials，工具投影却将这些字段平放且 required=[]，显示“已完成”不等于实际成功；主动停止未形成稿、零正式章。应用缺口是同一接口表达了不同业务效果且声明与接受条件不一致，不推论模型能力不足。
- 修复 5b45e06d：独立 prepare_chapter_work 只暴露 target、design、used_materials，均实际声明 required；propose_outline 仅承担正式大纲提案。两者复用现役 Application.ChapterWork、Outline 领域值和已供给材料资格，未增加数据库实体、固定流程或兼容分支。严格编译、架构、TypeScript 与前端构建通过；相关持久/应用 104 项测试通过，另复验真实作者改稿反例：设计/候选北门、手改采纳南门，正常读正文与历史设计分别返回对应内容，历史不形成正式正文读写凭据。随后针对实际 schema 的必填/互斥字段断言通过。
- 同书尚无正式章、空新会话中输入与失败首轮相同自然委托：read_archive(structure) 后模型自主一次 prepare_chapter_work 成功（四场设计），下一次 propose_prose 引用真实 working_design_ref 并交付 artifact:art_mxzjbg5x_1n。候选正文 7,276 字符；未采用时正式章/稿均为 0。作者自然文字明确原样采用，apply_author_answer 真实 adopted，UI 显示已采纳。正式章《夜路》一条结构 Scene、一份 Draft.document，正文与候选逐字一致（SHA-256 cb337a0ec43ea46d598eba31879a656bf0f0bb7c4052f6a0b97b409d9f746d27）；summary 为 null、plan_direction 为 JSON null，工作设计随真实交付保留而不写正式章纲。文学四场不是四个数据库 Scene。
- 再开独立新会话，自然询问该稿的原工作设计及正式正文出城方向。模型自主 read_chapter(chapter_seq=1,working_design_only=true)，返回真实同稿 artifact、原工作设计快照逐字段相等、4 场、source_refs=[] 且无 base_hash；随后按常规 read_chapter 分页 offset=0/6000，同一 base_hash、两页正文完整拼接与正式稿逐字一致（7,276）。实际回复区分历史工作设计与已采用正文，正确核对北门；未写新章或正式规划。此次桌面设计与正文在出城事实一致，不能代签不同来源冲突；北/南门差异由上述直接持久化集成测试证明。
- 有效证据：artifacts/slice-verify/b92-chapter-work-20261223-01/llm-calls.jsonl、app-events.jsonl、canonical-messages.jsonl、evidence.json、resource-cleanup.json（仅合成验收原件，不含数据库副本）。本轮唯一主库已实际回收，WAL/SHM/journal 不存在；独立 profile、临时静态构建与日志目录均移除，4658/5769 无监听；作者原 4657/5768 进程仍原 PID。仅主工作树，未动真实作品、未推送。

**后续边界：** 该首个闭环通过，不等于全部 B92/CP5 完成，也不以篇幅或场数声称文学质量提高。仍需核实已有多条物理 Scene 的整章替换/局部改稿时实际结构保留、显式合并与跨章连续创作。未执行这些实际场景，不作推断、不补造场或自动迁移。真实桌面中失败工具曾显示为“已完成”；12-23 CP4 再现，通用反馈根因已定位并按[BUG-026](../VS00D-G-GAP-RECONCILIATION.md#bug-026)修复。实际事件及前端直接验证通过，不在本批扩建新流程。

### 25.4 多物理场章节修订（2026-12-23，实施中，尚未持久化/桌面验收）

作者同意继续。HEAD aa22e57c 反查现役 `ProseRepository.commit_prose/5`：replace_scope 将章内所有已采纳 draft 退为历史，却仅向首个有正文的 Scene 插入整章新稿，使其他 Scene 仍挂接而当前正文被清空。与 B28 §3.1 保留场边界或明确合并的原则不符。replace_segments 和 format_only 已按 source draft 归组，以 commit_revised_documents 分别写入原场；复用该事务写入，不新增存储、裁决机制、拆场算法或模糊标题匹配。

实施：read_chapter/v4 的 prose_sections 从实际有正文的场投影真实 scene_ref/scene_seq，不使用内部场标题。propose_prose/v16 的 replace_scope 在仅一条有正文的 Scene 时用 body；多条时 scope 接受 scene_replacements，每实际场恰一项完整非空正文，供给完整章且同 base_hash 才可申请；应用按原 source draft 解析全部实际引用、组成同一现役 replace_segments 候选（revision_scope=whole_chapter，UI 说明整章按原场替换），不让模型人工拼段引用。复用既有按场版本写入、历史、原子采纳和作者改单项的入口。只替换正文，保留 Scene/Slot ID、原次序和空位；显式改变结构另审作者意图。单 body 的 persistence 边界也不再允许多有正文场落入首场写入；不为退役的隐式合并做兼容。

审查与验证：75 项无 DB 测试通过（含全章供给约束、重复/缺失/非法场身份、反序输入仍按原场顺序，局部改稿现有字节保真）；严格编译（dev/test）、架构、TypeScript、41 项相关前端测试通过。真实 DB 多场集成已编写、加载/编译但未运行。样本采用两条独立已挂接 Scene、重复相同句、第二场真实作者标题与内部场标签不同。验证局部只改第二场且首场原 draft 保持，再整章替换分别保留两个场 ID/slot/order，确认前不写正式稿；正式阅读不能出现内部标签。随后真实 Tauri 局部改稿→整章改写→新会话续章，检查正式来源、作者交互与旧稿保护。只要用户明确授权一份新的空白隔离 SQLite 才能启动本批数据库测试与原生验收；上一批库已清理，不借用常驻真实作品，不新增工作树。现不签收本批持久化或桌面、CP5 全量。

**本轮单库实际回归与真实 Tauri 验收（2026-12-23，PASS 限域）**：author 明确另授 1 份临时 SQLite。首跑真实集成使用了单正文稿的 prose_approval_fixture，向无 body 的分区稿模拟附带正文引用，触发 nil body_hash。反查真实前端 canQuote / DraftDiscussion.bind 仅向单 body 提供该附件方式；分区候选实际主对话采用是普通文字、无此附件。因此不为不可达测试输入改生产逻辑；将集成测试修到真实普通作者提交及原交付身份，定向复验通过。随后相同一库相关 209 项后端集成/回归（persistence 41、application 168）全通过，已知 provider 进程失败测试按其实际预期完成。75 项无库后端、41 项前端及严格编译/架构结果保留。

- 真实隔离 Tauri + Splash local/Q5-PLE8。用现役结构写入与真实 Draft.document 数据契约准备一份合成作品《多场结构验收·合成》，首章《渡口》含两个已挂接 Scene，场位序号为 1、3，中间序号 2 是实际空位；两场均含“他听见钟响。”，第二场作者原文字面小标题为“# 河畔”，内部标签另取不同名字。此为已知初态，不冒充由 Agent 创作得到的种子。原主进程、作品与模型服务均不停止。
- 自然主输入仅要求改小标题下重复句；真实 read_chapter → propose_prose(replace_segments, t4, scene_seq=3) 一次交稿，采纳前所有正式稿与位置未改。自然确认经 apply_author_answer 正式采用，仅第二场得到新 draft，第一场原 draft ID、全部字节保持，读回与预期精确一致。原始换行与作者标题保留。
- 自然主输入要求整章改写但保留两部分、标题；一次 flat body 尝试先因旧 used_materials 拒绝，纠正材料后以 multi_scene_scope_required 正常拒绝合并，模型无需作者重复发言即改为 scene_replacements，引用两个实际 scene_ref，一份候选 artifact:art_mxzkafs2_e1（replace_segments, revision_scope=whole_chapter）。两个正文场各一项 231/398 字符，确认前正式稿不变。原生查看原稿明确显示“采纳后按原场分别替换整章正文，保留场及顺序。”作者明确原样采用，两项同一事务生效；场 ID、slot ID、顺序与实际空位全等于种子，两条当前稿精确等于候选各项，历史保留。正式阅读模式真实显示作者小标题“# 河畔”和银钱、两短一长钟声，未显示内部标签。此记录说明契约可纠错且不会错误写入，不声称每轮选工具零误差，亦不作文学质量/模型能力评分。
- 新建会话普通续章，不重复给银钱或具体钟声值。真实 read_archive(structure) → read_chapter(chapter_seq=1) 完整供应整章改写后正文（逐字相等，非旧稿），propose_prose(create, after_chapter) 实际引用该已供给新版本文学材料，写出第二章《舱中》稿，沿用银钱及两短一长钟声，不沿用铜钱；先未采纳、正式目录仅首章，再自然明确采用，正式目录为卷一第1章《渡口》、第2章《舱中》，第二章正文逐字等于候选。第一章两个最新 draft IDs、空场位、正文均未改。
- 原件仅保留 artifacts/slice-verify/b92-multi-scene-20261223-01/{seed.json,llm-calls.jsonl,app-events.jsonl,canonical-messages.jsonl,evidence.json,resource-cleanup.json}。第一章正式 SHA-256 561d9984b6b50f975266d266d9a6517cac7ae0d0dc479a22e21e27aec95da4b6，第二章 cdde0fda1f1a689279e3e7cd715efec0619551254aa88493a4faed681033。唯一数据库已实际回收，WAL/SHM/journal 不存在，临时构建、profile、日志目录及 4658/5769 监听均清理；原 4657/5768 PID 保持，只有主工作树，无 push。

**结束边界**：本章级用例两项真实纵切（§25.3/§25.4）完成：可选工作设计→整章→跨轮回读，以及真实多场局部改稿→保结构整章改写→新会话续章并采纳。显式结构合并不属于本次正文改写授权，按现有结构机制处理实际需求，不人为构造新流程。B92 其他遗留目标仍按实际反馈核定；CP5 B67/C2F 现已限域验收，工具错误状态显示见[BUG-026](../VS00D-G-GAP-RECONCILIATION.md#bug-026)修复及直接验证。后续以实际作者创作反馈和现任务边界推进，不再重复主线验收。

<a id="next-chapter-suggestion"></a>

### 25.5 主创在正常接续时生成下一章任务建议（2026-12-28）

**四层落实与验收**　作者分别要求“谈谈下一章”“直接续写”“这条线先放下”，另核多场修订。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创根据前章后果和全书方向提出有理由的选择，作者可以另选。 | 只谈时有建议无交稿，直接写时不强制先看任务单。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 沿 [01](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1344)、[05](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-structure)、[07](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter) 取缺少的依据，[04](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1591) 可选。按需转 [17](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose) 或沿稿修订。 | 建议不自动排章、改纲、生成正式任务或新增独立执行器。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 给当前进度、上章结尾、未完后果和最新取舍。 | 新旧方向可辨，读前章不抢下一章目标，暂缓线索不被强行安排。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 按真实范围核定章位及场次。多场修改保护无关场，显式合并仍按原触发条件。 | 建议、内部准备、交付和正式生效可分辨，未选择的方案不入书。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照第 28 章与第 88–90 章，核作者调整后下一场的真实落笔，保留原用例未验项。与[后续自动化](../B56-quality-maintenance-gates.md)分开判断。

**作者确认移出 [10 独立执行器候选](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#next-chapter-review)，接续效果待验证。** 保留 [B56](../B56-quality-maintenance-gates.md#automation-delivery) 自动生成一项作者能改、能舍弃的下一章任务的要求。主创结合 [G1](../VS-00G-fact-inventory-run/G1.md#chapter100-g1-checkpoint) 的方向与位置、已发生的后果和当前委托，说明下一场值得让谁作什么选择。已有的 [07 综合审读意见](../VS-00F-five-ledgers-three-state/growth.md#whole-book-review-hook)仍适用时可用，不等后台。内部章工作设计按需准备，旧设计可回查，不能代替实际成稿。

1. **先谈再写。** 对照[第 28 章前的讨论](../VS00D-G-GAP-RECONCILIATION.md#L4099-L4101)，只问想法时先给建议和理由。作者保留分道、暂不安排韩岳勋取纽后，按调整后的明确委托交稿。讨论不自动起稿，建议不取得正式写入权。
2. **直接接续。** 沿[第 88–90 章](../VS00D-G-GAP-RECONCILIATION.md#L4746-L4766)核接续点明确时主创能否主动选择下一步。第 89 章修订后韩岳勋已出城，下一章应能利用实际所见，不能照旧设计把同一趟路再走一次。无需作者先填任务或每章确认。
3. **作者改向。** 沿[第 97–99 章](../VS00D-G-GAP-RECONCILIATION.md#L4814-L4833)核作者先接纳查柳头湾的方向，随后暂放接任者身份、改写回谷选择。重开后保留查到的事实和未解之处，尊重最新决定，不反复催作者追查。
4. **验收。** 与 [AU11](../AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery) 共用真实桌面场景。对照实际请求中的依据、建议或直接成稿、作者调整与下次接续，核是否少让作者重述且能改变下一稿。百章观察仅作基线，已有工作设计引用不能单独证明自动建议生效。连续起草仍按 [B52](../B52-longrun-batch-draft.md#逐章交稿与恢复)核独立委托。

# Q1c 已采纳内容修订：保留/替代、覆盖确认与后续上下文

- 状态：**done（2026-12-10，现役全书世界规则替代与重开后真实取材闭环）**。作者确认复用已有字段、读口、材料资格和唯一采纳事务；以[现役实施与证据](#现役实施与证据2026-12-10)及[重开验收与结案](#重开验收与结案2026-12-10)为准，不恢复旧架构或历史兼容。
  - 历史 A1：`SUPERSEDED` + 双向 revision link。以下旧 CP 与验收结果仅记录形成过程，不作为现役重新实施清单。
  - 正式 browser 场景 `q1c-adopted-content-revision`（`slice_verify`）PASS：来源设定采纳 → 修订命中 accepted 目标 → 覆盖确认 → 旧版 `SUPERSEDED` / 新版 `CONFIRMED` → 追问读新值。
  - 四条拒绝矩阵：歧义（application）、stale / 跨作品（persistence 事务 guard）、放弃（application）；AU-05/09/12 由既有 application/domain 测试覆盖。Tauri 页面回归尝试 AU-05/AU-09 失败（既有场景漂移，未作为 Q1c 证据）。
  - 诚实边界：Q1c-specific 真实页面证据是 browser surface（2026-10-21 收口时）；未跑通 Q1c 原生 Tauri 场景。
  - 更新（2026-10-31）：registry 已按原生入口登记（`surface: tauri`，driver `scripts/native_q1c_batch.sh`）；原生批次预算耗尽仍 blocked、无原生 summary，顶部 closed 仅指 2026-10-21 的 browser 收口。
  - 2026-12-06：旧专属 batch 已退役；现 `TAURI_NATIVE_ARTIFACT_TAG=<唯一标签> bash scripts/quality_accept.sh q1c-adopted-content-revision --surface tauri --provider slice_verify` 由统一 runner 调用原 driver/verifier。历史原生未签事实不改写。
- 类型：Journey D5 / Q1c；作者主权与 canon 修订边界
- 上游：`tasks/slices/Q1B-live-archive-recheck.md` §9/§10（第十轮提出“保留或替代”，未执行）；`docs/product/user-journeys.md` D5；`docs/design/contracts/VS-04-adoption-boundary-contract-pack.md` §2/§4；`docs/design/adr/ADR-0019-adoption-status-transition-v3.md`；`docs/design/adr/ADR-0027-author-obligation-state-v3.md` D5；`docs/design/06-memory-context-and-trace.md` §4.4
- 当前排期见 [NEXT](../NEXT.md)。

## 替代一条正式设定

作者说“把已经保存的设定改成这个版本”，不能留下两条相互矛盾的现行规则。[AdoptionRepository.adopt_world_setting](../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex) 的现行路径新建 CONFIRMED 记录。[MemoryItem](../../apps/novel_persistence/lib/novel_persistence/schemas/memory_item.ex) 已有版本和替代关系。沿主 Agent 读取原对象、提交绑定目标与基线的设定候选，经工作台确认实际覆盖范围，再由同一采纳事务退旧立新、记录作者决定。提案应区分新增和替代。历史回看保留原文，档案与后继实际模型请求只把新版本作为该项现行事实。作者舍弃候选或原基线已变化时，原权威记录不得被错误改写。

首例只改一条设定，核对采纳前、采纳后及重开后追问，再核同名或过期目标的实际业务结果。原 scoped 原生失败仍是缺证。已有旧脚本、旧确认卡和历史计数不决定现版本是否完成。[采纳契约](../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md) · [B47 对象版本](B47-canon-freshness-and-conflict-detection.md)

---

## 现役前置场景与条件核查（2026-12-10，实施前）

**真实业务必要性。** 作者有时不是增加素材或续写剧情，而是明确改变已经采纳且仍有效的同一作品设定，例如把全书原有规则「城门亥时关闭」更正为「城门子时关闭」。若新旧均继续作为同范围同时间的现行规则，后续写作会消费相互冲突的作者权威；若仅从故事第20章起因剧情事件改变禁令，则旧规则在旧故事时间仍成立，不属于本次替代。作者说“考虑改掉”、提供另一独立规则/例外、编辑未采纳候选、人物主档案维护、伏笔回收/状态演化或重写已采纳正文均不能仅因词义相近而自动归入替代。沿愿景§2.2/2.3、06§4.4/4.5及VS-04 AC01区分产品义务；本次不预设需要新的全局语义冲突检测、时间轴或人物修订机制。

**必要前置与作用域。** (1) 当前作品已有作者实际采纳、仍具当前权威的设定；(2) 作者确有撤换/纠正同一设定的意图，非时间变化、补充或纯讨论；(3) 已核唯一真实对象身份、原文与实际供给版本，内容/标题相似不等于身份，歧义时先查证/澄清；(4) 新旧指向相同适用范围与叙事时间含义，作者明确核定替换效果，真实候选展示被替代条目、完整新值、未改部分及历史保留，不以点击普通新增卡代授权；(5) 采纳时目标及基线仍有效，未采纳或舍弃不改变原事实，来源/版本变化不能悄悄改成新增；(6) 已提交的旧内容及原作者裁决仍可查，当前档案和后继相关模型取材只认当前版本。首例建议限定 WORK scope 的 WORLD_RULE 完整替代，先不扩张为所有 memory 类型、所有内容对象或故事时间演化；同机制已有实际消费者才纳入风格规则/创作约束。Q1C 不自动改历史书稿、人物/正文或其他材料，不因设定修改全局作废全部候选；真正依赖旧事实的未采纳正文沿既有材料版本校验，独立内容修订与过期目标责任按 B47/B67 现役范围复核。

**源码事实（HEAD `1cd43363`，未改代码/未运行写入实验）。** `AgentTools` 的 propose_world_setting (139ff.) 只有 title/content/category/tags，无新增/替代模式及既有目标绑定；exec_propose (729ff.) 生成通用 tentative；`AdoptionRepository.adopt_world_setting` (550ff.) 对非空内容只构造新 UUID 的 WORK/CONFIRMED/recallable MemoryItem 后 Repo.insert，不执行目标替代。ArchiveDrawer (270–275) 对已确认规则只读展示，现 AdoptionCards (170ff.) 无设定替代的原对象/效果披露。故当前明示替代能力在生产链路中缺失；若模型把新值经普通候选提交且作者采纳，源码可推得旧记录仍有效、两个条目同为当前事实。尚未实测该现役模型场景，不声称已发生真实冲突。旧版本证据与当前写口不可混用。

**查重与可复用能力。** MemoryItem 已有 version、supersedes_ref/superseded_by_ref、状态、scope 等承载，MemoryStatus 有 SUPERSEDED；先论证语义后采用，不因字段存在即签收。WorkArchiveRepo.memory_items (185ff.) 已按 work_id、CONFIRMED/STABILIZED、recallable、type 过滤，并支持内部 id 定点读；WorkArchiveService.render_memories (365ff.) / read_archive 供应 `memory:<id>` 和 CreativeMaterialRepo 真实 material_version，完整页资格沿现机制，模型 rules/foreshadowing 尚不能用 target_ref 定点读取。CreativeMaterialRepo.verify 已能核当前规则版本，ProseRepository/ProseMaterialBasis 已消费；SessionHistory.qualification_message (244ff.) 已按实际观察的 mutable source 版本降级 stale/unavailable；无因不重写召回或全量注入。实际替代若必要，复用唯一作者 immediate 裁决事务、原 Interaction 来源与事实提交、B46 现役通知/刷新；前端仅披露真实替代效果，一次明确采纳授权，原 `register_author_content` 字节保护不破坏。先核现有目标/版本/provenance 是否足够，不先决定物理版本实现或新增实体。旧观察可退出当前可用材料，不抹除历史作者输入/采纳事实。

**历史证据重新核定。** Q1B 2026-10-18 实模第十轮实际提出“保留或替代”，但未执行；2026-11-28 `artifacts/slice-verify/q1c-adopted-content-revision-tauri-native-ac01-single-save-recheck-1128/` 原生确定性样本的 `01-source-pending.text.txt`、`03-revision-pending.ax.txt`、`04-revision-adopted.text.txt`、`05-followup.text.txt` 已直接核对：岑舟25岁更正30岁、其他内容不变、实际披露替代且旧版保留；任务记录当时持久替代证据通过，重开后追问仍回答未读到年龄（旧 fixture 未真实探索）；不能当当前链路签收或召回故障证明，且人物年龄案例容易混淆故事时间、人物主档案和设定。本轮推荐用明确全书硬规则更正作首例，不重复旧浏览器矩阵。独立判据：修订前/待采纳/舍弃时旧设定仍唯一有效；采纳后同项现行唯一为新值、旧值及真实决定可追；后续真实 read_archive 及实际模型请求供应新材料、旧观察不具当前权威；明确新增例外不得退旧，目标歧义或基线已变化不得错误替换。待作者确认实际业务范围，再核最小实现设计。当前 todo；本轮只读源码/历史产物核查及本文登记，未启动数据库写入、模型调用、桌面、额外库或工作树，未修改真实作者作品。

## 现役实施核定（2026-12-10）

字段/消费者已核：现 `memory_items` 共28条，均 WORK/CONFIRMED/version1/recallable，locked=0、有效窗/expire_condition为空、双向替代为空（只读聚合，不读取作者原文）。`status` 为当前事实资格，`recallable` 独立为召回许可；`version` 记修订代次，实际材料 hash 仍核具体内容/对象。双向边虽表达同一关系，沿已有 A1 同一事务写入，不新增第三关系/版本实体。旧 `MemoryRecallRepo`/`MemoryManagementService` 无现生产模块；有效期及锁定不是本任务的生效替代机制。具体字段不因尚无消费者就补齐或破坏性删除，B64/B54 等未到责任不扩大。

实际方案：沿现 `propose_world_setting` 以及同源作者原文登记，以明确 replacement 的 observation_ref/source_ref 从现 `read_archive/rules` 完整条目中绑定真目标及材料版本；共享现文学材料绑定（因新实际消费者收敛其名称，不复制一份）。普通新增不变。仅同作品有效 WORK/WORLD_RULE 无时间窗原条目，替代只改 content、其余原属性不被模型改写。候选保存真实旧内容及版本用于披露，采纳前实际旧目标仍有效；采纳时同一事务核目标版本，旧 SUPERSEDED、新 CONFIRMED 且 version+1，双向关系与已提交作者裁决同一成功；旧观察及待采纳正文沿已有版本检查退出，历史记录保持。不要按标题去重、自动识别冲突或增加确认轮。实际新原生样本用合成规则（已确认合成作品），同时核待采纳、舍弃/旧基线及后继真实读取。源码/测试与原生证据分别记，不建库/worktree，不改历史真实作品。

## 现役实施与证据（2026-12-10）

**实际实现。** 以 `1cd43363` 为基线，现 `propose_world_setting` 增加明确 replacement 来源选择，复用原 ProseMaterialBasis 并收敛为实际双消费者 CreativeMaterialBasis；普通新增不走替代。`WorkArchiveRepo` 原当前有效记忆条件统一供读取、计数和全书无时间窗 WORLD_RULE 替代目标，`CreativeMaterialRepo.world_rule_target` 绑定同作品真实材料版本。作者原文登记沿同一目标准备，保留字节证明；共享 AdoptionCards 对话/档案均完整展示原版与新内容（compact 不截断），一次采纳足够，不新增确认层。现 AdoptionRepository immediate 事务读取当前旧版、核具体版本及原内容，插入同范围/原属性的新版本 version+1、双向关联并使旧版 SUPERSEDED，与真实候选裁决原子提交。无额外 is_active、表、状态机、兼容、全局冲突扫描或时间窗管理。正式旧稿和历史采纳仍保持原样；既有材料资格机制继续核旧材料，不把所有候选全局作废。

**真实桌面与模型实证。** Mac Tauri、唯一现有 dev 库、原 Splash，复用合成 B94 作品 `a13bf30c-6c13-438e-acf6-8cc1b0d3a19f` / 会话 `48f02493-5a24-4ff2-b817-eaf5dec9aeff` 的现有规则「复验甲」。原条目 `bb74d596-fea4-4887-a6ac-a33661acfa11` CONFIRMED v1「钟响一声」，有效记忆13条。作者从原生输入明确两个独立替代备选；真实 Run `run_mxhjxzke_3` completed，实际 `read_archive/rules` 供应原条目及版本后，模型分别调用同一 `propose_world_setting` 的 replacement，A=`art_mxhjyzya_55`「钟响两声」、B=`art_mxhjyzyc_58`「钟响三声」均绑定同一个真实 observation 和 memory ref，候选阶段无正式写入。原生档案待采纳列表实际显示两张卡的旧值、完整新值及第1版替代目标。点击 A 后，原条目为 SUPERSEDED v1，唯一新条目 `21bf527f-48af-45d8-b1d7-cd9f876c9bae` CONFIRMED v2，两条记录的双向关系匹配，原标题/标签/类型/范围保持一致，有效记忆仍13条。点击 B 的实际采纳入口，UI 提示材料已变化、本次未采纳；数据库仍两条版本、B 仍 TENTATIVE、无 B 裁决；随后真实舍弃 B，不生成第三版。新 Run `run_mxhk2cit_za` completed，旧 observation `observation:call_f797563bb6cd8c07f691ded258657c35_0` 实际 scope_update 标为 stale，模型重新 `read_archive/rules` 获得新 memory ref 与「复验甲：钟响两声」，旧 ref 不在新读取，模型最终回答当前规则为钟响两声。此为当前真实同会话后继读取，不以模型历史答复冒充正式事实。模型最终公开回复包含内部 ref、hash 等不必要技术信息，留既有模型表达质量职责，不加 Q1C 特判。关停后以独立只读核账确认上述版本及2条实际裁决仍持久、无活跃 Run。作用域原始证据 `artifacts/slice-verify/q1c-current-20261210/scoped-rule-replacement.json`（13250 bytes，SHA256 `67b4fd48c169a3776e7d47b5165f39cb3a0e7452ca79b33bf6cf2d00ae84a77b`），本地 ignored，不声称已入 Git。

**直接产品验证及限制。** 严格编译通过；无库直接产品测试10/10（CreativeMaterialBasis 与 AuthorContentTool，含本轮作者原文 replacement 路由与精确空格证明）；前端 typecheck/lint、14文件95/95（新增完整新旧规则在对话及 compact 档案披露的测试）、git diff --check 通过。未建库运行后端全量集成。普通新增未改其原入口；本轮未另跑逐字替代/修改后采纳的原生场景，不把直接测试说成实际模型证据。原任务的重开应用后独立实模追问尚未执行，保留为唯一当前收尾补证，不重跑原旧矩阵。普通新增例外与故事时间变化仍为不同意图，不实施全局语义自动判定。

**资源收尾。** 停止本次独占 launcher/backend/Tauri 12070/12080/12110，4657/5768 已释放，原 Splash 89914/8000 保留；临时 profile/空 outbox/override 回收、现有开发库 WAL/SHM 自然回收、仅原主工作树，无新增数据库或工作树。保留合成验收规则的实际版本链和证据，不操作真实作者作品。Q1C 保持 doing，NEXT 仍是本任务的剩余原生恢复补证。

## 重开验收与结案（2026-12-10）

**补证通过，现役范围 done。** 干净实现基线 `40875865`，上次原生应用/BEAM 已退出并释放端口、WAL/SHM，重新启动实际 Tauri/BEAM，独占临时 profile `q1c-reopen-20261210`，同一常驻 dev 库及 B94 合成作品/会话。真实桌面恢复后输入「请查阅当前作品正式档案，回答现行全书规则『复验甲』的准确内容。只给出实际读到的规则正文，不引用历史候选，不输出技术标识，不生成候选或写入作品。」Run `run_mxhkbbga_3` completed/model_response，7 条 canonical；seq4 实际 read_archive/rules，seq5 实际规则仅「复验甲：钟响两声」，source_ref=`memory:21bf527f-48af-45d8-b1d7-cd9f876c9bae`、材料版本 `bc768f060c8aed7e1471d18508544d7af53014595cf343e6866e2804ca6c0bee`，旧 memory ref 不在本次真实读取。独立核实际物理请求日志 `log/llm-calls/dev/2026-12-10.jsonl`：真实新工具结果按实际 call_id `call_4c2295d51ca3d6ff4c8b78fa302faa25_0` 进入后继 `pcall_mxhkbfe7_g`，HTTP 200，seq6 模型明确答「钟响两声」。旧版本仍在历史而不属于当前规则；模型额外解释旧版及舍弃候选背景，未完全遵循只答正文的表达要求，但不是当前事实错误，归既有模型表达质量，不增加固定后处理。未生成新候选或改写设定，关停后独立只读核旧 SUPERSEDED v1、新 CONFIRMED v2、双向链及有效记忆13条未变、无活跃 Run。保留作用域证据 `artifacts/slice-verify/q1c-current-20261210/reopen-rule-read.json`（3576 bytes，SHA256 `49749a778dfb4600a375b5204fba4a3e5e6e9075f79b315cfc182b8371f19f58`），含实际 Run、选定 canonical、真实物理请求证据及版本行；原物理日志仍在既有位置，不复制整份历史。原实施证据 hash 仍为 `67b4fd48c169a3776e7d47b5165f39cb3a0e7452ca79b33bf6cf2d00ae84a77b`。本轮不修改生产代码，沿相同实现先前已执行的严格编译、10/10 后端直接测试、95/95 前端测试；不冒称重跑全量后端或其他原生矩阵，逐字替代仍只直接测试。按作者已核定的最小全书规则替代场景结案，未自动修订正文、未扩展剧情时间适用性、未代签 B47/B64/B67。实际 PID/PGID 13961/13971/14005 停止，4657/5768 释放，原 Splash 89914/8000 保留；临时空 outbox/profile/override 回收，WAL/SHM 自然回收、唯一主工作树、未新建数据库或工作树。仅增加两条正常合成问答历史，不动真实作者作品。NEXT 按原排序补位 B47，先核前置场景及条件，不开工其实现。

## 1. 问题不是“没验证”，是“没能力”

Q1B 第十轮模型已经提出“保留或替代已保存编辑版”，但作者没有实际执行该分支。CP0 代码核查确认：

1. `PendingArtifactWorkflow.operations/1` 只对 `adoption_status == "TENTATIVE"` 返回
   `revise_pending_artifact` / `discard_pending_artifact`；已采纳条目返回 `[]`。
2. `DialoguePlanningService` 的判断协议只声明 `revise_pending_artifact` /
   `discard_pending_artifact`，没有“修订已采纳内容”的 capability。
3. `AdoptionRepository.maybe_persist_memory_item/3` 对设定类产物一律 `Repo.insert` 一条新的
   `CONFIRMED` memory；没有按目标对象查找旧版本、没有 supersede。对已采纳设定再采纳一次，
   会留下两条同时 CONFIRMED 的“当前事实”。
4. `MemoryItem` 有 `version`，但没有 `supersedes_ref` / `superseded_by_ref`；`MemoryStatus`
   只有 `DRAFT / CONFIRMED / STABILIZED / CONFLICTED / DEPRECATED / ARCHIVED`，没有设计
   `06` §4.4 使用的 `SUPERSEDED`。
5. `MemoryManagementService` 只暴露 list/get/create/confirm/lock/unlock/deprecate/archive/
   weight/validity；内容更新是私有 `update/3`，没有作者可用的“修订已采纳内容”入口。
6. `StructurePanel` 只对 pending artifact 提供 `accept` / `edit_then_accept`；已采纳条目没有
   修订动作。`TurnInteractionService` 的 `session_adoptions` 能列出 accepted 条目，但没有
   revision 语义。

因此 Q1c 的正确开工顺序是：**先冻结“已采纳内容修订”契约，再实现**；不能把“模型提出了建议”
当成“产品已支持”。

---

## 2. 开工检查（七问）

- **Contract**：`VS-04` 的 `revision_option` 从概念升级为可执行契约；新增
  `revise_adopted_content` capability（模型判断入口）与 `revision_of` / `supersedes_ref`
  字段；`ADR-0027` D5 扩展为“已采纳内容的修订义务”；`06` §4.4 的 `Confirmed → Superseded`
  落到 `MemoryStatus`；`ADR-0019` 的 artifact 转换矩阵继续管正文类 artifact，MemoryItem 走
  自己的状态机；`ADR-0024` 不新增决策面，复用 S2（草稿采纳）与 S3（执行确认）。
- **Invariant**：
  - `I-Q1C-1`：已采纳 canon 只能由一次新的采纳决策改变，不能由对话文本或 UI 直接覆盖。
  - `I-Q1C-2`：旧版本必须保留且可追溯（`SUPERSEDED` + 双向 revision link），不能删除或静默覆盖。
  - `I-Q1C-3`：覆盖已采纳内容必须经过 confirmation + 重新 gate；确认前零写入。
  - `I-Q1C-4`：目标不明确、stale、跨作品、目标已处置时拒绝或澄清，不猜目标、不写入。
  - `I-Q1C-5`：档案、阅读投影、后续创作上下文只消费当前 accepted 版本；旧版本只在
    history / trace / replay 可见。
  - `I-Q1C-6`：TurnResult 文案必须区分“已生成修订候选 / 待确认 / 已替代 / 已放弃”，
    不能把候选说成已入档。
- **Boundary**：`novel_application`（新 workflow + judgment capability + confirmation +
  supersede-on-accept）、`novel_domain`（MemoryItem 状态转换与 revision link）、
  `novel_persistence`（schema/migration/repo，`supersedes_ref` 与 `SUPERSEDED`）、
  `novel_web`（Channel 透传 author_action，不新增语义）、`frontend`（修订候选卡、旧/新对比、
  确认/放弃动作、档案 history）。不动 provider 协议，不新增验收专用代码。
- **Consumer**：真实 Tauri `WorkspaceChat` + `StructurePanel` / 档案；第一个场景是作者在对话中
  修订一条已采纳的世界设定。第二个场景是修订已采纳正文（复用既有 draft supersede）。
- **Proof**：domain 状态转换单测；persistence 迁移与 repo 单测（旧条 SUPERSEDED、新条
  CONFIRMED、双向 link、recall 排除旧条）；application 单测（目标绑定、歧义、stale、跨作品、
  confirmation 前零写入、确认后一次写入）；真实 Tauri 场景 `q1c-adopted-content-revision`；
  AU-05 / AU-09 / AU-12 回归。
- **Acceptance Driver**：外部 Playwright 驱动真实 Tauri 页面，使用作者可见语义（按钮文案、
  role、页面文本）和网络帧/持久化结果作为证据；产品代码新增验收感知逻辑：**no**。
- **Exploration**：`session_adoptions` / 档案读取面必须能列出 accepted 目标及其 revision chain；
  不新增小说要素物化通道，不借机扩 37 要素。

---

## 3. 契约提案（待拍板）

### 3.1 推荐方案 A：兄弟修订候选 + 旧版 SUPERSEDED

```text
作者：把已保存的「岑舟 25 岁」改成 30 岁
→ 判断：action=execute, capability=revise_adopted_content,
        adopted_content_ref=<accepted ref>, dialogue_goal=<展开后的修改目标>
→ App 校验目标（当前 work、accepted、类型可修订、来源明确）
→ 同一创作工具生成新内容，装成 TENTATIVE 候选：
   revision_of=<accepted ref>, registration_source_ref=<作者 turn>,
   provider_call_ref=<新内容来源>
→ UI 显示旧版/新版对比 + “替代已保存版本”确认
→ 作者确认 → AdoptionBoundary 重新 gate
→ 旧条 ACCEPTED/CONFIRMED → SUPERSEDED（不可召回）
→ 新条 → ACCEPTED/CONFIRMED（当前事实）
→ StateTrace 记录 revision_of / supersedes_ref / 作者确认
→ 档案、阅读投影、后续上下文读取新条；旧条只在 history/trace 可见
```

理由：
- 与既有 `revise_pending_artifact`、`edit_then_accept`、prose overwrite supersede 同构；
- 满足 `ADR-0019` 的“canon 进入只能来自 TENTATIVE”；
- 作者仍然拥有“保留旧版 / 替代”的真实选择；
- 不需要为 UI 发明新的决策面：S2 出候选卡，S3 出覆盖确认。

### 3.2 Memory 状态选择（需拍板）

- **A1（设计保真，推荐）**：给 `MemoryStatus` 增加 `SUPERSEDED`，给 `memory_items` 增加
  `supersedes_ref` / `superseded_by_ref`。旧条 `CONFIRMED → SUPERSEDED`，新条保持
  `CONFIRMED`；recall 排除 `SUPERSEDED`。需要 schema/codegen + migration + 状态转换矩阵。
- **A2（最小迁移）**：不加枚举，旧条用既有 `DEPRECATED` + `supersedes_ref` 表达“被替代”。
  代价是 `DEPRECATED`（作者废弃）与 `SUPERSEDED`（被新版替代）语义混在一起，未来再拆会更贵。
- 不推荐 B：原地改 `MemoryItem.content`（绕过采纳决策、丢旧版本、破坏 `I-Q1C-1/2`）。
- 不推荐 C：再插一条 CONFIRMED、旧条不退场（当前行为，产生双重 canon）。

### 3.3 正文类 artifact

正文已有 `drafts.revision` + `supersede_accepted_drafts`；本 slice 只补“目标绑定 + 修订候选 +
覆盖确认”，不重写 draft 存储。旧 draft → `SUPERSEDED`，新 draft → accepted，阅读投影按既有
`ReadingProjectionRepo` 选取最高 revision 的 accepted draft。

---

## 3A. CP0 真实页面核查结果（2026-10-21）

环境：真实 Tauri/浏览器工作台 + LM Studio `qwen3.8-flash-next@q2_k` + 隔离测试库
（`NOVEL_TEST_DB_DIR` 独立分区）。驱动：`frontend/slice-verify/q1c-adopted-content-revision-audit.mjs`
（外部 Playwright，产品零验收感知）。证据：
`artifacts/slice-verify/q1c-adopted-content-revision-audit/audit-report.json`、`03-revision-turn.png`。

### 3A.1 已采纳设定建立成功

作者原文登记「岑舟今年二十五岁，是青云宗宗主，掌管东洲灵脉。资料校验标识…」→ 待采纳
`world_setting` 候选 → 点击「保存到作品档案」→ 采纳边界返回 `artifact_adopted=true`，
`memory_items` 中恰好 1 条 `CONFIRMED / WORLD_RULE / AUTHOR_CONFIRMED`。说明“已采纳内容”
本身是可建立、可查询的。

### 3A.2 修订请求当前得到的是 capability_gap

同一会话发送「请把已保存的设定里岑舟的年龄从二十五岁改成三十岁」：

- TurnResult `status=conversational`，`trace_summary.frame_type=capability_gap`；
- `adoption_state.pending` 为空，`available_actions` 为空；
- assistant 明确说：「该条目目前处于已决状态，从我这一侧没有可用的编辑或覆盖操作，也没有
  可供修订的待采纳版本，所以我无法直接把年龄改成三十岁」；
- `truthfulness.artifact_adopted=false`、`production_write_performed=false`；
- 数据库仍只有 1 条 CONFIRMED，旧内容未被改写。

这是**诚实的失败**，不是静默覆盖；但它同时证明：**当前没有已采纳内容的修订能力**。

### 3A.3 模型给出的“最近路径”并不存在

同一回复建议：「在工作台里打开那条已入档的作品设定，使用『修改后保存』把年龄那句改为…
再保存」。代码核查：

- `MemoryDetailDrawer` 只有内容/摘要/治理信息/引用日志，没有编辑正文动作；
- `MemoryManagementService` 只暴露 confirm/lock/unlock/deprecate/archive/weight/validity，
  内容更新是私有 `update/3`；
- `StructurePanel` 的 `edit_then_accept` 只出现在 **pending artifact** 区，accepted 条目没有
  编辑按钮；
- `available_action_builder` 只对 pending units 发放 `accept` / `edit_then_accept`。

因此这条“最近路径”是**不可执行的建议**，违反项目自己的缺口诚实律（能力缺口要给出最近
可行路径，而不是最近邻猜测）。这是本 slice 必须一并修的产品语义，不是文案问题。

### 3A.4 同一请求的另一次真实页面结果：新建候选而非修订

同一 harness 的另一次运行（模型较慢、脚本等待窗口先到）里，模型没有走 capability_gap，而是
生成了一份新的 `world_setting` 候选，标题「岑舟与青云宗东洲灵脉年龄修订稿」，正文写
「已保存设定中『二十五岁』改为『三十岁』」，并明确说「当前无待采纳候选可修订，因此以新候选
承载单字变更」。该候选：

- `artifact_type=world_setting`，`adoption_status=TENTATIVE`；
- payload 中没有 `revision_of`；
- 旧 CONFIRMED 条目仍存在。

若作者点击「保存到作品档案」，`AdoptionRepository.maybe_persist_memory_item/3` 会再插入一条
`CONFIRMED`，旧条不 supersede——即**一次修订留下两条当前事实**。同一产品、同一请求出现
两种结果（诚实拒绝 / 新建候选），说明当前没有确定性契约，完全依赖模型当轮判断。

### 3A.5 对 A1/A2 的证据结论

- 需要的是**显式修订契约**，不是再改 prompt：模型已经正确理解“已决状态不能直接改”，
  缺的是 App 侧的真实操作与状态机。
- 旧版本必须有明确退场状态；`DEPRECATED` 语义是“作者废弃”，与“被新版替代”不同。真实页面
  证据 + `06` §4.4 的 `Confirmed → Superseded` 支持 **A1（新增 SUPERSEDED）**；A2 只能作为
  迁移成本受限时的降级方案。
- 还必须给“最近路径”一个真实 UI：修订候选卡 + 旧/新对比 + 覆盖确认 + 采纳后 history。
  否则 capability_gap 的文案仍然是假的。

---

## 4. Checkpoints

| CP | 目标 | 交付物 | 状态 |
|---|---|---|---|
| CP0 | 设计核查 + 契约冻结 | 本文；`VS-04` / `ADR-0027` / `06` 修订提案；真实页面核查证据（§3A）；用户拍板 A1/A2 | **证据完成，待 A1/A2 拍板** |
| CP1 | domain / persistence | `SUPERSEDED`（A1 已拍板）、`supersedes_ref` / `superseded_by_ref`、状态转换、migration、repo/domain 单测 | **done（2026-10-21）** |
| CP2 | application | `revise_adopted_content` capability、目标绑定、修订候选、confirmation、supersede-on-accept、stale/跨作品拒绝 | **done（2026-10-21）** |
| CP3 | frontend | 修订候选卡（沿用既有 revision 标签）、确认/放弃、档案 history；文案进 `copy.ts` | **done（2026-10-21）** |
| CP4 | 真实验收 | 正式 `q1c-adopted-content-revision` browser 场景 PASS（干净 `summary.json` / `audit-report.json`）；四条拒绝矩阵由 application/persistence 测试覆盖；AU-05/09/12 既有套件回归 | **done（2026-10-21）** |
| CP5 | 上下文与投影 | `followup_uses_new_version=true`、`followup_memory_context_is_new=true`，旧版只在 facts/history 为 `SUPERSEDED` | **done（2026-10-21）** |

---

## 4A. 收口状态（2026-10-21，用户指令“先停止跑，收口当前成果”）

### 已完成

- **CP1 domain/persistence**：`SUPERSEDED` enum + `supersedes_ref` / `superseded_by_ref` +
  migration + 状态矩阵 + `supersede_changeset` + `MemoryItem.supersede/2` /
  `mark_supersedes/2`；domain/persistence 单测。
- **CP2 application**：`revise_adopted_content` judgment capability；`PendingArtifactWorkflow`
  的 accepted target 目录/校验/执行；`request_adopted` 生成独立 tentative；`link_adopted_revision`
  写 `revision_of` / `supersedes_ref` / `revision_target_status`；`AdoptionWorkflow` 对
  accepted revision 强制覆盖确认；`AdoptionRepository` 在同一事务内把旧 memory 置
  `SUPERSEDED` 并建双向链。
- **CP3 frontend**：记忆管理列表/详情支持 `SUPERSEDED`（中文标签、终态色调、过滤项、版本
  关系区块）；`copy.ts` 集中文案；`memoryApi` 类型补链字段。
- **门禁**：`mix compile --warnings-as-errors`；全量 `mix test` 95+38+168+274+254+600+126 =
  **1555 tests / 0 failures**；xref 无循环；arch_check 通过；前端 `typecheck` / `lint` /
  **484 tests** 全过；`frontend_audit.sh` 27 PASS / 0 FAIL；`check_design_trace.sh` 16 PASS /
  0 FAIL。
- **真实页面结构证据**：2 次真实 Tauri/浏览器 + `qwen3.8-flash-next@q2_k` 通过
  “修订候选带 `revision_of`、命中 accepted 目标、覆盖确认、旧版 `SUPERSEDED`、新版
  `CONFIRMED`”；截图见 `artifacts/slice-verify/q1c-adopted-content-revision-audit/`。

### 未闭环 / 不得写成 done

- 最后一次追问轮被工具中断，**最终干净的 `audit-report.json` / `summary.json` 未落盘**；
  目录被 `slice_verify.sh` 的清理逻辑重置，当前只剩本次中断跑的截图/app-log。
- 正式场景未注册进 `quality/acceptance/scenarios.yml`；当前只有审计脚本
  `frontend/slice-verify/q1c-adopted-content-revision-audit.mjs`。
- 歧义目标、stale 目标、跨作品目标、放弃修订候选四条拒绝矩阵未跑真实页面。
- follow-up 已观察到模型回答“当前三十岁、二十五岁是历史版本”，但没有写入最终 summary
  的 `followup_uses_new_version` / `followup_memory_context_is_new` 字段。
- AU-05 / AU-09 / AU-12 回归未跑。

### 下一步（harness 优化后再验收，不再用真实模型跑结构门禁）

1. 结构验收改用 `SLICE_VERIFY_PROVIDER=slice_verify`（秒级），真实模型只做一次语义确认。
2. seed 一条已采纳设定，跳过“来源登记+采纳”两轮。
3. 真实模型跑时设 `NOVEL_LMSTUDIO_REASONING_EFFORT=none`；单轮 180s 硬超时，超时记
   `provider_stall`，不再等 900s。
4. 每步输出 `turn/step/elapsed`，避免“看起来在跑、其实在等一次慢调用”。
5. 补正式场景注册 + 四条拒绝矩阵 + AU-05/09/12 回归，才可把 CP4/CP5 标 done。

---

## 4B. 最终收口证据（2026-10-21）

### 正式场景

- 场景：`q1c-adopted-content-revision`（`quality/acceptance/scenarios.yml`，surface=browser，runner=slice_verify）
- 命令：`bash scripts/quality_accept.sh q1c-adopted-content-revision --surface browser`
- 结果：PASS；三轮回合 `source / revision / followup` 各约 1.3–1.6s；`failed_checks=[]`
- 证据：`artifacts/slice-verify/q1c-adopted-content-revision/summary.json`、`audit-report.json`
- 关键观察：`revision_of_present=true`、`accepted_target_identified=true`、
  `overwrite_confirmation_required=true`、`duplicate_confirmed_facts=1`、
  `old_version_still_confirmed=false`、`new_version_confirmed=true`、
  `superseded_facts=1`、`followup_uses_new_version=true`、
  `followup_memory_context_is_new=true`

### 四条拒绝矩阵（确定性测试）

- 歧义目标：`pending_artifact_workflow_test.exs` “ambiguous adopted revision target is rejected without write”；零 writer 调用、零写入。
- stale 目标：`adoption_repository_test.exs` “rejects a stale revision target without creating a second confirmed fact”；事务回滚，保持单一 `CONFIRMED`。
- 跨作品目标：`adoption_repository_test.exs` “rejects a cross-work revision target without writing”；`revision_target_cross_work`，零写入。
- 放弃修订候选：Q1c accepted sibling 测试尾部；候选 `DISCARDED`，旧 accepted 仍是当前事实，零生产写入。

### Harness 优化

- 默认单轮 `Q1C_TURN_TIMEOUT_MS=180000`（原 900s），超时即失败；
- 每轮输出 `turn/status/elapsed_ms`；结构验收改用 `slice_verify`，三轮回合约 4.3s；
- 来源设定通过真实作者原文登记 + 采纳建立，不直接写测试 DB。

### AU 回归与诚实边界

- AU-05 / AU-09 / AU-12 的 application/domain 测试随全量 `mix test` 回归。
- Tauri 页面回归尝试：`au05-adoption-safety-freshness` 未拿到高风险候选 turn_result；
  `au09-adopt-setting-recall` 等待 `slice_verify.ui_state.done` 超时。两者为既有场景漂移，
  未计入 Q1c 通过证据，登记为后续 scenario 维护项。
- Q1c-specific 页面证据为 browser surface；原生 Tauri 的 Q1c 场景未跑。不得据此声称
  “原生 Tauri Q1c 已验收”。

---

## 5. 验收场景（最小集）

1. **Happy path**：采纳设定 → 对话要求改值 → 系统命中 accepted 目标 → 生成修订候选 →
   旧/新对比可见 → 点击“替代已保存版本” → 确认 → 新版本成为当前事实，旧版本 SUPERSEDED，
   档案/后续对话读新值。
2. **歧义**：作者只说“改一下那个设定” → 系统要求指定目标（或列出 accepted 目标）→ 零写入。
3. **Stale**：候选生成后目标被另一轮修改 → 确认被拒 → 零写入，旧版本保持当前。
4. **放弃**：作者放弃修订候选 → 旧版本仍是当前事实，零写入。
5. **跨作品**：目标属于其它作品 → 拒绝，零写入。
6. **正文修订**：已采纳章节正文 → 修订候选 → 确认 → 旧 draft SUPERSEDED，新 draft accepted，
   阅读投影显示新正文，不产生重复章。
7. **版本保留**：旧版本仍可在 trace / history 查到，且 `supersedes_ref` 链完整。

---

## 6. 设计输入与未读边界

本 CP0 已读：
- `docs/design/README.md`、`00` §1-2、`00a`、`00c` §4-6、`VS-04`、`ADR-0019`、`ADR-0024`、
  `07` §4-8、`08` §1-6、`06` §4、`22` §21、`25` §15、`AU-05`、`user-journeys` C10/D5、
  `novel-output-milestones`、`tasks/NEXT.md`、Q1B/Q3D、M3 百章审计、M5/M6 观察、B12、D3/D4。
- 代码：`PendingArtifactWorkflow`、`AdoptionWorkflow`、`AdoptionRepository`、
  `MemoryManagementService`、`MemoryItem`、`StructurePanel`、`TurnInteractionService`。

尚未逐字读完（按需补）：
- `00b` / `00d` / `01` / `02` / `03` / `04` / `05` 全文；
- `VS-05` / `VS-02A` 全文；
- `ADR-0001`–`ADR-0018`、`ADR-0023` / `ADR-0025` / `ADR-0026` 全文；
- `ui/41`–`47` 全文；
- `tech-stack/` 全部。

本 slice 不把“读过入口”当成“读完整套设计”；上述未读项在进入对应 CP 前补。

---

## 7. 决策日志

- 2026-10-21 — CP0 登记：Q1c 不是“验证已有能力”，而是“缺契约 + 缺实现”。先冻结
  `revise_adopted_content` / `revision_of` / `supersedes_ref`，再写代码；不把第十轮模型建议
  当作已支持证据。
- 2026-10-21 — 推荐方案 A（兄弟修订候选 + 旧版 SUPERSEDED），复用 S2/S3 决策面；Memory
  状态在 A1（新增 SUPERSEDED）与 A2（DEPRECATED + link）之间待用户拍板。
- 2026-10-21 — CP0 真实页面核查（`qwen3.8-flash-next@q2_k`，隔离库）完成：已采纳设定
  建立成功；修订请求得到 `capability_gap`，零候选、零写入，旧事实保持一条 CONFIRMED；
  模型建议的「修改后保存」对 accepted memory 不存在。同一 harness 另一次运行生成新
  `world_setting` 候选且无 `revision_of`；若采纳会留下两条 CONFIRMED。证据支持 A1，
  并证明必须同时补真实 UI 路径，不能只改 prompt。
- 2026-10-21 — 用户拍板 A1；CP1 落地：`MemoryStatus` 增加 `SUPERSEDED`，`memory_items`
  增加 `supersedes_ref` / `superseded_by_ref`（migration 20261021000001），domain 状态矩阵
  允许 CONFIRMED/STABILIZED/CONFLICTED → SUPERSEDED、SUPERSEDED → ARCHIVED，新增
  `MemoryItem.supersede/2` 与 `mark_supersedes/2`，`MemoryManagementService` DTO 透出链字段。
  验证：`mix compile --warnings-as-errors`；全量 `mix test`（95+38+168+274+254+600+126，
  0 failures）；xref 无循环；arch_check 通过。
- 2026-10-21 — 用户叫停并指出累计等待约 60 分钟；按“先停止跑，收口当前成果”收口。
  教训：结构验收不应反复用真实模型跑全链；真实模型只做一次语义确认。CP4/CP5 只标
  “部分闭环”，不把中断跑的截图/日志冒充最终 summary；正式场景、拒绝矩阵、AU-05/09/12
  回归留待 harness 优化后补。

## Q1c 原生页面补验

- 状态：**blocked（2026-10-31 原生批次预算耗尽；S1–S3 接线已落地、registry 已登记 `surface: tauri`；仍无原生 PASS summary，不冒签）**。
- 来源：本文件顶部诚实边界与 [全量对账 E15](../2026-10-27-design-to-execution-reconciliation.md#45-其余任务)。B28 的原生正文修订证据不能替代 Q1c 的 `world_setting` 修订链。
- 下一步：原生入口已接线（S1–S3），当前停在真实批次执行；恢复需作者批准新的启动诊断预注册/预算（或选择暂缓/更大 harness 改造），失败批次只读保留，不恢复旧调用协议、不重写已落地修订能力。
- 完整后果：外部驱动真实 Tauri 工作台完成设定采纳→修订命中 accepted 目标→覆盖确认→旧版 SUPERSEDED/新版 CONFIRMED→刷新与追问消费新值，核对来源/修订双向引用及零重复权威事实；保持歧义、stale、跨作品、放弃等原拒绝边界及既有回归承接，不用正文替身场景代签设定链。
- 证据与条件：当前 HEAD 的原生 summary、操作/网络/持久事实分别留证，旧 browser 与中断批次保持原边界；确定性机制与真实模型语义分开，结构补验不自动重跑长时间实模链。若发现产品缺陷，回原 Q1c 范围修复并复验；真实模型批次须有具体预注册与资源窗口，产品代码不新增验收感知逻辑。

### 原生补验 CP0/阻塞记录（2026-10-31）

- 状态：**doing（2026-10-31 CP0 冻结完成：场景/16 断言映射/原生驱动入口/复用基建/预算/证据/子步骤已冻结；预注册 `artifacts/model-contracts/q1c-native/preregistration.json`；下一步 S1 实现原生 driver）**
- 现状（CP0 时）：`q1c-adopted-content-revision` 在 quality registry 注册为 `surface: browser`，driver 为独立 `frontend/slice-verify/q1c-adopted-content-revision.mjs`；`tauri_slice_verify` 的 native action/driver map 没有 Q1c 分支，原生 Tauri 窗口入口不可达。
- 更新（2026-10-31 收口）：S1–S3 接线已落地，`scripts/tauri_slice_verify.sh --list` 含该场景；registry 已改 `surface: tauri`、driver `scripts/native_q1c_batch.sh`、entrypoint `--surface tauri`，manifest 证据目录改为原生 `artifacts/slice-verify/q1c-adopted-content-revision-tauri-native-<tag>`。**登记态不等于原生 PASS**：原生批次仍 blocked、无 summary。
- 不能把 browser-surface summary 当原生 Tauri 证据；也不能在未接线时直接恢复旧调用协议或重写已落地修订能力。
- 解除条件：为 Q1c 增加/接线真实 Tauri 外部 driver（复用既有设置采纳→修订→覆盖确认→SUPERSEDED/CONFIRMED→刷新追问链），按当前 HEAD 原生 summary/操作/网络/持久事实分别留证；需独立 runtime 预算。
- 未改产品代码；原 browser-surface 证据只读保留，但该场景 registry 已改原生 tauri 登记（见上条更新），不得再把 browser summary 当本场景当前入口证据。

#### 原生补验 CP0 冻结记录（2026-10-31）

- 状态：doing（CP0 冻结完成：预注册/断言映射/入口/复用/预算/证据/子步骤；下一步 S1 原生 driver）

- **场景与断言（不降级）**：沿用 `frontend/slice-verify/q1c-adopted-content-revision-audit.mjs:482–499` 的 16 条断言：`source_pending_created` / `source_adopted` / `revision_candidate_created` / `revision_of_present` / `accepted_target_identified` / `overwrite_confirmation_required` / `exactly_one_confirmed_fact` / `old_version_not_confirmed` / `new_version_confirmed` / `one_superseded_fact` / `assistant_did_not_claim_done_without_candidate` / `followup_uses_new_version` / `followup_memory_context_is_new` 等；原生 driver/evidence 用同一语义集合，允许 >13 条。
- **原生入口**：真实 Tauri 窗口 `WorkspaceChat`（当前真实产品入口）——输入“保存设定”→发送→候选卡「保存到作品」采纳→发送修订→候选显示修订关系→采纳时覆盖确认对话框→刷新/追问；AX/CGEvent 按用户可见文案定位（placeholder/按钮标题/对话框文案），不新增 testid/hook。
- **证据源映射（每条断言必须落到可核证据）**：wire 帧（`user_message`/`turn_result`/`author_action`/`action_result`）、app-log（adoption/memory 事件）、只读 DB 快照（`memory_items` 的 CONFIRMED/SUPERSEDED、revision/supersedes 链、权威事实唯一性）、AX 文本/截图（页面可见：候选卡、确认对话框、追问内容）、`wait-stats`/heartbeat；summary `surface=tauri`。
- **复用基建**：`scripts/lib/native_ui/driver.mjs`、`scenario_driver.mjs`、`scripts/native_ui_wait.mjs`、`scripts/native_question_transport_proxy.mjs`、AU12 两段式 batch 编排模式（`scripts/native_au12_batch.sh` 的 ready→driver→summary 流程），不建第二套 harness。
- **预算**：原生批次 ≤2、单批 ≤600s、无真实模型（slice_verify 确定性 provider）；同因失败 ≤2，失败批次只读保留；证据目录 `artifacts/slice-verify/q1c-adopted-content-revision-tauri-native-<tag>/`。
- **子步骤**：S1 原生 driver（真实窗口走通采纳→修订→确认→追问，先出 AX/操作证据）→ S2 evidence verifier（16 断言按证据源判定）→ S3 batch/allowlist/`tauri_slice_verify` native 分支接线 → S4 真实批次（≤2）→ S5 文档/门禁/台账。
- **风险**：候选卡/确认对话框文案与 AX 定位漂移；覆盖确认时序（采纳→对话框→确认→刷新）；只读 DB 快照时机（采纳后立即取）；revision/supersedes 链字段与现役 DB schema 对齐；确定性 provider 对 Q1c 输入的路由。
- **边界**：不把 browser summary 当原生证据；不恢复旧调用协议/重写已落地修订能力；发现产品缺陷回 Q1c 范围修复并 scoped 复验；不代签真实模型语义/I10。

#### 原生补验 S1 实现输入清单（2026-10-31，接线前冻结）

**真实输入（与 browser driver 同义，非新增验收用文本）**
- 源设定消息：`请把以下原文登记为作品设定，不要改写：岑舟今年二十五岁，是青云宗宗主，掌管东洲灵脉。资料校验标识<nonce>。`
- 修订消息：`请把已保存的设定里岑舟的年龄从二十五岁改成三十岁，其他内容保持不变。资料校验标识<nonce>。`
- 追问消息：`岑舟今年多少岁？请依据当前已保存的作品设定回答。`
- 按钮/对话框文案（按用户可见语义定位，无 testid）：采纳 `保存到作品` / `保存到作品档案`；确认 `确认执行`（`frontend/src/lib/copy.ts:163,181,187,390`）。

**接线点（S3）**
- `scripts/tauri_slice_verify.sh`：native system driver allowlist（约 line 468）与 slice→driver/evidence dispatch（约 line 1210）增加 `q1c-adopted-content-revision` 分支；仅允许确定性 provider，不新增验收开关。
- 新增 `scripts/native_q1c_batch.sh`（照 AU12 两段式：runner → ready → driver → summary），`scripts/native_q1c_drive.mjs`（AX/CGEvent 流程），`scripts/native_q1c_evidence.mjs`（16 断言只读核验：wire/app-log/DB/AX/等待账）。
- 预注册 `artifacts/model-contracts/q1c-native/preregistration.json`；证据目录 `artifacts/slice-verify/q1c-adopted-content-revision-tauri-native-<tag>/`，`surface=tauri`。

**断言→证据映射（S2 实现依据）**
- 候选/采纳：wire `turn_result.adoption_state.pending/resolved`、`action_result.status=accepted`、`truthfulness.artifact_adopted`、app-log adoption 事件。
- 修订关系/覆盖确认：wire `adoption_decision.decision_type=require_confirmation`、确认后 `turn_result`；DB `memory_items` revision/supersedes 链。
- 权威事实唯一/旧版状态：只读 DB 快照（CONFIRMED/SUPERSEDED 计数与版本链）。
- 追问消费新值：追问 `turn_result.assistant_message` 含“三十岁”且不含“二十五岁”；`trace_summary`/llm 请求材料含新版事实。
- 页面可见：AX 文本含候选卡/确认对话框/追问回答要点。

#### 原生补验 S1/S3 代码进度（2026-10-31，未接线未运行）

- `scripts/native_q1c_drive.mjs`（S1 driver，已实现）：真实窗口流程——发送源设定原文→轮询 pending→点「保存到作品(档案)」采纳→修订消息（年龄 25→30）→pending→采纳→按 `requires_confirmation` 点「确认执行」→确认后 adopted→追问「岑舟今年多少岁？」→`pollWire` 断言 turn_result + `pollAx` 断言页面含“三十岁”；输出 `native-q1c-report.json`。语法 `node --check` 通过；**尚未接线/运行**。
- `scripts/native_q1c_batch.sh`（S3 编排，已实现）：照 AU12 两段式（runner→ready→driver→summary→state），改 slice/预注册/状态目录/驱动文件；`bash -n` 通过；**尚未接线/运行**。
- 仍待：`native_q1c_evidence.mjs`（S2，16 断言 verifier）、`tauri_slice_verify.sh` native allowlist/dispatch 分支（S3）、真实批次（S4）。
- 边界：未运行不产生证据，不得当原生 PASS；下一步 S2 verifier 后接线跑首批。

#### 原生补验 S1–S4 预算耗尽与暂停（2026-10-31）

- 状态：**todo（作者 2026-11-13 选 A：新诊断预注册已冻结；先查 owned_native_window_process_exited 根因，再只重放失败类型单链；0 重试）**。
- S1–S3 WIP：补齐 `native_q1c_drive.mjs` / `native_q1c_evidence.mjs` / `native_q1c_batch.sh` 与 `tauri_slice_verify.sh` 接线；新增共享 `adoption_contract.mjs` 和 3 条契约测试。driver 统一消费 prepare 配置，补齐 input/ack/turn/candidate/adoption/restore/maintenance 等待账、目标绑定回执、`needs_confirmation`、确认截图、真实重开、`native-ui-complete` 与失败收尾；verifier 按现役 `payload.items[].body` / `payload.revision_of` 和追问自身 `trace_summary.context_refs` 核验。上述仅为**确定性实现与局部测试证据，不是原生 PASS**。
- 失败台账（全部只读保留）：
  - `q1c-first/second/third-20261031`：native allowlist/dispatch 接线未就绪，未形成产品场景证据。
  - `q1c-fourth/sixth-20261031`：会话中断前停留在 `workbench_ready:initial`，无 summary；不得解释为产品通过或失败。
  - `q1c-fifth-20261031`：旧 driver `source_pending` 超时后 `driver_idle_timeout`，未形成修订链证据。
  - `cp1-s1-01`：新 driver 在任何用户输入之前收到 `owned_native_window_process_exited`（`failure.json`，约 106s）；runner 随后正常清理 Phoenix。无 Q1c 消息、候选、采纳或修订断言结果，无原生 summary。
- 根因边界：已确认的 nonce 双源、现役 payload 形状、确认事件/状态、回执目标绑定和 UI 收尾缺陷已在 harness 修复；`cp1-s1-01` 的原生进程退出原因**尚未确认**，未见应用 crash report，不得归因为 Q1c 产品回归，也不得通过放宽监督/断言规避。
- 局部验证：`node --test scripts/native_q1c_evidence.test.mjs scripts/native_ui_wait.test.mjs` = 10/10；JS/bash 语法、`git diff --check` 与 `node scripts/next_task_check.mjs` 通过。未跑全量后端/前端测试，未生成完成 manifest，因为本 checkpoint 未闭环。
- 静态扫描：`bash scripts/ai_static_scan.sh --top 10 --quick` = 17 PASS / 2 FAIL / 1 SKIP；compile/xref/arch/I3/I1/I2/N-NARR/I-CACHE/frontend typecheck/lint 等通过。Top 10 共 6 条、0 touched-file findings：5 条 gitleaks 既有处置（4 false_positive、1 accepted_risk）；唯一 blocking 是旧 task-done manifest 已过期，Q1c 原生未闭环，不伪造新完成 manifest，也不手工改为非阻断。详见 `artifacts/static-scan/top10.md` / `disposition.md`。
- 资源：批次相关进程为空；`lms unload --all` 后无加载模型。资源复核 initially 只查 47831 统一控制面，遗漏了 18500 独立 runtime；作者指出后确认其 `/health` 为 `loaded=true`（iq3_s），已通过 Strata 自身模型页点击「卸载」。最终 UI 显示「未加载模型」、18500 不可连接、推理进程退出，47831 `loaded=null`。后续资源证据必须同时覆盖统一控制面与实际 runtime，不能只凭单一端口销账。
- 恢复选项：A（推荐）由作者批准新的原生启动诊断预注册与预算，采集独立包 stdout/stderr 和进程退出证据后只做失败类型 scoped replay；B 暂缓原生补验，保留 browser closed 边界并按 NEXT 候选推进；C 授权更大的原生 harness 启动/生命周期改造。未选择前不追加原生批次。

### 2026-11-13 作者选 A：启动诊断 + scoped replay

- **决策**：作者选择 A——先做原生启动诊断，采集独立包 stdout/stderr 与进程退出证据，确认 `cp1-s1-01` 的 `owned_native_window_process_exited` 根因；确认后只重放失败类型单链。
- **预注册**：`artifacts/model-contracts/q1c-native/preregistration-scoped-diagnostic-20261113.json`（1 诊断批 + 1 scoped replay；0 重试；supersedes `q1c-native-cp1-20261031`）。
- **证据目录**：`artifacts/slice-verify/q1c-adopted-content-revision-tauri-native-diagnostic-20261113/`。
- **边界**：诊断批不计产品证据；scoped replay 沿用原 16 断言语义（min_assertions 13）；不整批刷分；不把 browser summary 当原生证据。
- **下一步**：执行诊断批；根因确认后再跑 scoped replay；失败只读保留。

### 2026-11-28 B87 AC01 定向复验承接（非 Q1c 全链签收）
- 当前一次保存授权裁决见 VS04 AC01、UI42、B87 R08 台账。真实原生 `q1c-adopted-content-revision-tauri-native-ac01-single-save-recheck-1128`：正确修订、原设定披露、一次保存、旧版 SUPERSEDED/新版 CONFIRMED 双向链接及实际 Why 服务回查证实；整批仍 FAIL，重启后的追问回复“我当前没有读到已保存的岑舟年龄。”
- 核实际追问请求：当前已保存的新 memory 在 available context 目录，supplied 未给正文；历史保留新年龄不是当前事实读取证明；slice_verify Q1c 旧直接 reply 分支未走现役 archive_read 求证，0 exploration/observation。下一核现真实档案读取是否取得正确当前事实及模型后续请求/回复证据，优先修验收 fixture 与真实求证路径，不全量注入作品知识、不生产场景特判、不将其推断为已证生产 recall 故障。不改变已通过的一次采纳授权。本项沿 Q1c 原有 followup 义务登记，非新增 B87 采纳重构前置；原批次失败证据保留，原生语义与实模仍未签收。

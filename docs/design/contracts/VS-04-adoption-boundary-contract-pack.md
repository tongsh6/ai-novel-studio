# VS-04 Adoption Boundary Contract Pack

> 状态：draft for ADR-0010 and ADR-0016 acceptance（2026-05-07）
>
> 角色：为 `tasks/slices/v3/VS-04-candidate-selection-adoption-boundary.md` 关闭实现前文档 blocker。本文是 VS-04 的 contract pack，不是 implementation plan，不授权代码实现。

---

## 现行采纳、重传与替代

2026-12-09 前向设计，达成度见对应任务。主 Agent 交付带来源的暂定候选，工作台只提交该候选真实可用的动作。应用在采纳持久化边界核作品、目标、来源、动作、必要的源版本和实际编辑内容，作品变更与回执共同提交。相同动作与内容重传只产生原结果，同一动作被换成另一份内容需明确拒绝。已有正式设定被修订时，新提案应绑定旧对象及基线，作者明确确认后才按版本关系替代。旧原文可回查，阅读、档案和模型查询须消费相同的当前事实。实现时先查现有 Interaction 裁决、MemoryItem 版本字段与事务能力，再决定最小增量。[B46](../../../tasks/slices/B46-persistent-adoption-inbox.md) · [Q1C](../../../tasks/slices/Q1C-adopted-content-revision.md#替代一条正式设定)

**2026-12-09 B93 结构位置采纳补充**：真实 slot 与实际内容对象分别有稳定身份，候选中的拟建两类身份不授正式事实资格。reserve、attach/detach、move/swap、空位移除及组合设计/正文写入复用唯一现有作者裁决事务；目标位置已占用、已移除、错作品/层级、实际依赖未成立或必要基线改变均不得误写或自动重绑。只改变派生编号不等于内容改变；真实范围与当前预览仍须符合作者裁决。已正式建立的独立空位置可由各正文候选任意顺序填充，不强制先采纳其他正文；若尚有实际结构依赖则诚实反馈，不自动采纳或补造前置。保留真实候选、原作者决定及历史 before/after；脱挂不等于删除作者内容。具体结构语义只归 [VS-00J 最新位置契约](VS-00J-volume-structure-and-blueprint-contract-pack.md)，B93 核实施，不新增裁决账、平行写口或通用调度器。

**B93 前后端责任收敛补充**：正文正式持久化由 ProseRepository 在 AdoptionRepository 唯一作者裁决事务内组合实际正文计划、结构、稿件版本和派生效果，候选身份/共用结构前置/作者裁决回执仍归原裁决 owner，不另建写事务。前端 `schemas.ts` 的 AuthorDecisionCommandSchema 对真实候选动作（普通采纳/舍弃与携带作者编辑的采纳）和实际目录动作作分支类型校验，socket 统一编码和解析真实结果，业务组件不拼协议、不虚构来源字段。后端继续负责实际裁决资格与写入，前端类型校验不替代服务端验证。

**B93 正文候选统一执行契约（2026-12-09）**：create、append、replace_scope、replace_segments 是同一正文候选对象的不同合法操作，使用唯一现役 `prose-candidate/v3`。领域 ProseCandidate 组合 ProseCreation 的结构/场目标计划及修订所需正文版本与实际 read_chapter 来源；ProseTool 按既有工具契约准备候选，绑定实际所用文学材料（material_basis，可明确为空）与相关位置依据，不能把模型提交的来源或历史候选当作已供应事实。原作者裁决使用同一当前候选准入及实际持久事务；旧版本/无版本原件仍可读、可舍弃，不授 accept/edit_then_accept，不为旧候选猜造身份、补写来源或自动迁移执行。正式正文、原作者裁决和历史回执不改写。当前版本名称只表达执行契约，不改变四种产品功能；局部正文精确替换、完整覆盖与尾部追加的源区间规则继续沿原 ProseRevision，结构与文学版本分别见 [VS-00J](VS-00J-volume-structure-and-blueprint-contract-pack.md) 与 [VS-00C](VS-00C-creative-context-assembly-contract-pack.md)。完成度及真实事务/原生验收见 B93，源码门禁不代签。

**2026-12-11 VS-00G 人物/设定候选的材料依据（前向设计）**：按 [VS-00C 创作材料来源收敛](VS-00C-creative-context-assembly-contract-pack.md)，人物与设定提案复用现实际文学材料选择与版本核验，author_source 原文证据、revision/replacement 写目标基线各自保持职责。材料依据由应用产生，候选及原作者裁决记录保存真实依据、实际编辑和正式对象 effect，既有采纳事务中复核必要源版本；无旧依据的自由创作或作者主动设定仍可正常裁决，不要求正文先行。若作者编辑内容，不把原始生成依据误称为编辑后文字的逐字证明，真实作者编辑与原提案的关系保留。舍弃不写正式事实，来源失效不得静默换绑、降级为无依据提案后自动采纳。先沿现有历史记录做来源展示与回查，不新增写事务、来源实体、历史迁移或补造证据；已成立的作品事实不因其历史来源变化自动撤销。此段待实施验证，不改变历史采纳结果。

**B93 确定性作者结构纠错**：现作者动作事务同时承接已明确确认的直接结构操作。此操作不伪造 candidate、source_turn_ref 或 artifact_ref；采用真实目录动作及绑定版本，在同一裁决事务内提交结构效果和 Interaction 中直接作者裁决事实。原候选裁决与直接动作分别保留真实来源，模型请求按既有 author_decisions 供给真实会话裁决，直接动作以实际 interaction 决策 ref 去重，候选仍以原 artifact_ref 绑定。直接动作重复回执指向原记录，不额外生成采纳历史。具体空章资格与保全边界见 VS-00J，未运行数据库验证不代签。

### 作者直接管理作品资产（2026-12-11）

作者在档案核对概览、目录、人物、设定、待采纳信息时，可能有明确的直接修正（如亲自修正一句正文），也可能需要 AI 协作。2026-12-11 作者澄清 AU-12 和 B93 均正确，应结合分析，而非全面开放档案编辑或取消 correction。以下为分责原则；逐对象、操作与合法字段的详细设计和验收归 [B101](../../../tasks/slices/B101-author-direct-work-asset-editing.md)，不得把候选分类示例当作已授权写口。

- **按操作而非对象分责**：查看/引用不写，派生结果、历史证据、内部身份及状态不作自由编辑。已明确目标、源版本、作者实际新值或确定性业务操作且合法效果可核定时，由应用直接执行；需要 AI 解释作者的模糊目标、生成文字、推理、协商/协调文学内容时，从档案准备原有 correction/创作意图回到对话。作者直接修改不要求系统推断他未授权的其他改动。风险与是否需模型判断是不同维度：高影响但已明确且合法的操作按实际业务要求披露影响并确认，不因规模/风险强制模型介入；效果未定义、依赖不明的操作不直接开放。不能自动把作者已给出的具体文字当 prompt 再生成。
- **正式资产与候选分责**：经业务契约核定的作者显式保存是直接作者裁决，不伪造模型候选、对话、前台创作 Provider 调用或采纳动作，保存不依赖模型理解、生成或批准；提交后已有必要派生维护不因此禁止。待采纳产物仍以真实候选身份裁决，仅当存在合法业务编辑与实际消费边界才提供编辑后采纳，变化影响真实目标、操作范围或来源资格时按该业务规则重新核定，不能任意 patch 机器身份/计划/派生值。需要模型重新构思候选时仍回对话产生独立候选，不等于编辑后采纳。模型仅能提出候选，作者直接写口不进入 Agent 工具目录。
- **共同权威边界**：优先复用 B93 已有直接作者动作、AdoptionRepository 的裁决事务及 Interaction 真实回执、各业务对象已有领域操作/Repository；候选原件、作者实际编辑、目标版本、正式变更及实际来源可追溯。作者输入字节不经模型重写。正文局部修改复用既有正文版本、区间应用与实际场归属能力；未修改部分和无关资产不变。同一业务不变量由同一权威 owner 保证，不为档案和 Agent 各写一套规则或另建编辑数据模型。
- **状态与后继消费**：明确保存前的本地输入不产生权威写入。以真实 work_id、对象身份和读取基线核定合法动作；实际已变更的目标不得被过期编辑或旧候选静默覆盖。提交后沿既有作品通知/Query、正式阅读/导出与按需模型读取消费当前事实；已有摘要及依赖材料的失效/维护按真实依赖沿原 owner 处理。继承 08 §5 的设计/实现/进度三态与 VS-00J 的结构组织边界，设计与实现可存在偏差，改某对象不自动重写其他正文/设定或捏造进度，文学对账与协调交作者裁决。不把编辑制造为新 AgentRun。查看、取消、失败不产生正式变更。
- **范围纪律**：不因作者主权而把所有字段、结构化候选或业务对象一律开放编辑。AU-12 的核对、同源、只读浏览与 correction 入口、B93 的合法结构操作和空章保全边界保留；B101 按实际消费者核准新增直接操作。非空正文撤回/清空、结构脱挂、永久删除等各自含义与保全边界仍待核定，不能推定物理删除授权。此条不恢复已退役候选修订实现，不改变已确认的事实及历史证据，不声称各对象已实现直接编辑。

### 概况候选与待定稿可用操作（2026-12-13）

沿 [全书规划](VS-00G-fact-completeness-and-provisioning-contract-pack.md#全书规划在现有概况中的交付2026-12-13) 使用同一作品概况版本。模型提案和作者原句登记均绑定发起判断时实际供给的概况域版本。作者后来改名、采纳了别的概况，或旧稿缺少可核定版本，原件保留并提供重新讨论。列表、原卡和提交事务共用当前动作，不自动合并两个方案、不重写旧稿基线。仅修改概况中的一项时，其余字段原样保留，不据此建立章节或修改正文。

生成回执只说明交付时发生的事。主 Agent 按需读取待定目录和人物、设定、概况的原件时，同一收件箱提供读取时的 `available_actions`，只含动作种类及实际存在的重议原因。动作变化随该页来源版本更新，不能据历史回执或“待采纳”字样推断仍可写入。操作身份和写入权仍在真实作者动作及采纳事务。

### 待采纳正文的定向修订（2026-12-11）

P1 的第四、第五章真实作者反馈反复触发待采纳拟建章场被正确拒绝、随后完整 create 新备选。原 [VS-00M U2-C](VS-00M-model-interaction-request-response-contract-pack.md) 的定向修改、原稿保全及范围外字节不变义务仍有效；当前统一主 Agent/ProseCandidate(v3) 下有实际差额。真实证据、执行归属和首例见 [P1 第五章检查点](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#第五章事实核查与重复候选修订差额2026-12-11)。以下为待详细核定的前向方向，不恢复旧接口、不表示已实现。

- **业务区分**：全新备选继续合法 create；对确切待采纳正文的定向修改是从已有候选派生另一份待裁决内容，不是修改正式章，不是修改/自动采纳原候选，也不是 B101 作者亲自编辑后采纳。原候选为独立历史事实；修订后新候选保留原本合法的章场/写入效果及来源关系，目标改变另核实际新授权/结构计划。未采纳拟建身份仍不具正式对象资格。
- **来源、版本、范围**：复用 AdoptionRepository 的唯一真实 candidate_record/inbox、SessionHistory.proposal_receipts 与实际已供应内容的证据；按原 U2-C 义务取得当前同作品、同目标、当前 TENTATIVE 的候选原文及真实选段/覆盖，绑定 artifact identity 与内容 hash，不拿旧正文/摘要/同文不同对象/拟建章 ID 代替。查现役历史读口和候选详情能否真实供应该内容及操作资格，再决定最小工具输入/读形状，不把待采纳内容混入 canon read_chapter。局部只提交替换项，应用沿 ProseRevision 的真实区间/字节组合能力保存范围外字节，不伪造正式 Draft 或章节以复用算法；整份修订需明确整体授权和实际完整来源。原已使用材料及新实际依据按各自来源资格核定，不自动清除失效依赖，不将原作者 verbatim 标识误授给模型改写内容。
- **派生候选与裁决**：优先组合现 ProseCandidate 的既有正式执行计划与真实修订内容；沿同一 exec_propose/Interaction/AdoptionCards 交付独立候选及真实关联，原候选不覆盖、可分别核对/裁决，原稿舍弃不等同撤销已交付的独立修订稿。正式采纳仍由现 AdoptionRepository/ProseRepository 同一事务按实际材料、目标、位置和正式基线复核。若两份候选竞争同一实际创建/替换效果，分别采纳不得产生第二章或覆盖后来已改内容；须实际验证现结构/正文前置是否已保证这一点，不预建候选家族账、第二状态机或独立写口。原候选已采纳后新的修改应按正式正文操作语义核定，不能把原待采纳身份借作正式读写。
- **独立证明与边界**：先定当前第五章普通首稿的局部范围/不变内容/来源/合法效果，真实工具与候选原件核对。负例包括目标非当前待采纳、错作品/旧版本/未供应选段、越界重写、两份竞写正式位置、擅自采纳；全新备选仍可独立创建。其余现役正文形状保留原义务，按实际消费者核定。优先无库直测与明确授权的同一原生书稿验证，不因反复语义失误新增模型/规则补偿；不得以来源绑定证明文学判断正确。

**首个现役纵切落点（2026-12-11）**：现 `read_prose_candidate/v1` 读取同来源会话内实际普通单 body TENTATIVE 候选（create/append/replace_scope），原正文分页和 hash 由 ProseRevision/ProseCandidate 生成，作为独立 pending_prose 观察参与真实当前资格。现 `propose_prose/v6` 增加候选生成 mode `revise_candidate_segments`、`replace_candidate`；前者只允许实际供应的同源连续区间并机械保留其它字节，后者需本轮读全。二者都产出现有四种正式执行计划中原本的合法 mode，保留原目标及原材料依据，核新依据；记录实际 revision_of 及 read refs，不复用 author_verbatim 授权，保留原候选。普通局部删段允许空替换但整个稿不得空。真实采纳仍由原事务；本次直接机制及真实稿件纯验证通过，尚未完成原生事务验收。跨会话原材料证据定位、结构化 replace_segments 候选的定向修订尚待现有消费者核定；不得为此恢复旧系统或把首例限域签收为全部。状态与验收依据见 P1 原检查点。

**同作品跨会话候选协作（作者 2026-12-11 确认，P1 CP3）**：新会话真实续接已证实作品级 inbox 有两份第五章而模型无法发现；现 read_archive pending 目录承接发现。当前合法创作会话可按真实 artifact ref 读取同作品 TENTATIVE 普通单 body 候选，不要求生成来源会话等于当前会话。来源会话/回合/工具结果仍是原候选不可改写的来源，当前实际供应的候选页、正文 hash 与选段必须匹配其原绑定；旧候选的读取不授予原采用文学材料在新会话的已读资格。文学依据逐项携带真实 `source_session_id`，由应用绑定当次实际请求会话而非模型输入；已有单来源候选的真实依据归其生成会话，派生时补全此既有归属，保留已经记录的来源以支持连续多次跨会话派生。新依据仍仅从当前实际供应的正式材料产生。来源证据页按每项归属在同一作品的原会话读取对应 observation，不能以另一会话的同名回执、当前材料或当前候选会话替代。保留原依据版本与正式执行计划，提案及采纳仍走现有版本/位置/正式正文/结构事务核定；不清除失效依赖、不自动采纳、不复制旧会话。仍须真实 Tauri 自然作者路径验证候选发现、定向修改、证据查看、裁决和后继读取。结构化 replace_segments 候选的修订义务独立保留。

**同作品跨会话核对局部试稿（2026-12-12，B54 §7.4）**

正式稿和未采纳的局部替换可以给出相反的动作。作者换会话后仍应能逐项核对卡片上的原句与改句。复用当前作品的待采纳目录和 `read_prose_candidate`，以真实候选身份读取原件。普通候选沿正文页读取。局部替换沿已有结构化材料分页交付原提案的目标章、章基线、原句和改句，标清试稿来源。以同一候选及原替换内容核定版本，裁决后退出待采纳读取。对照现行正文须独立查章，旧章基线不证明当前仍可写入。

保留原替换项次序及作者逐项审读的边界，不拼造整稿，不把拟议改句授为正式材料，不授予普通整稿修订能力。跨作品、已裁决、非当前合法提案拒绝读取。本次只验证作者比较两稿及试接的实际路径。

**候选身份辨识（P1 CP2/CP3 实证补齐）**：同名候选不得由模型根据 ID、目录位置或标题推断先后/父子关系。唯一 inbox 由实际来源交付 interaction 的 inserted_at 投影 `source_delivered_at`（UTC ISO 8601；不是模型开始生成时间，也不是采纳/更新时间）；按已存在 `revision_of.artifact_ref` 在同一作品全部 inbox 记录解析 `revision_source` 的可读名称及来源交付时间，来源不可回查时仍保留实际关系而不补造事实。独立生成的旧候选只表达独立身份与交付时间。Agent pending 目录供应真实时间及显式修订关系，不授正文/正式文学资格；作者工作台与档案共享同一投影，隐藏机器 ref。不得以最新时间自动确定作者所指对象或替代原有裁决、版本校验。

### 创作决策生命周期与采纳意图分流（2026-12-11 作者确认方向）

**目标与责任**：长篇作品持续演进时，作者主要面对当前有创作价值的决策，而不是所有曾经生成的暂定产物。候选的创作价值可以长期存在，其原执行方案的当前资格及是否需要作者立即处理却不永久成立。贯彻愿景 §2.2–2.4 与上文作者直接管理作品资产分责：作者表达意图、裁决文学选择并授权实际效果；主 Agent 理解意图、按需求证、判断语义适用性与协调影响；应用供应可信事实、执行条件及权威事务，只作可证明的确定性判断。应用不检测到冲突不等于不存在冲突；模型判断与观察绑定也不等于文学正确性保证。以下为作者确认的产品方向和前向契约，实施及未决字段、状态转换见 [P1 生命周期检查点](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#创作决策生命周期治理2026-12-11doing)，不是已实现声明。

**三个不同维度，不先建三个持久状态机**：裁决事实（作者是否实际采用/舍弃，何种结果已经提交）；执行适用性（候选所表达的具体操作及所需依据在当前作品下是否还能成立）；当前关注/处理需要（现在需要决定、暂缓、继续讨论、历史参考）。现 work-wide inbox、真实候选身份、revision_of、裁决回执和已存在版本事实为共同来源。不能以可见性替代事务资格、把暂缓当舍弃、把失效当文学价值消失，或把历史记录删除当生命周期完成。任何实际状态转换须核 ADR-0019、现权威持久化、消费者及恢复语义；现矩阵不允许 TENTATIVE 直接转 SUPERSEDED/ARCHIVED，不能因已有枚举就偷用，也不为界面分组新增冗余状态。先用可由实际事实确定的投影；确需记录作者暂缓等独立事实时才核现 owner 和最小增量。

| 生命周期环节 | 产品行为与不变量 |
|---|---|
| 产生前 | 主 Agent 按实际作者意图决定是否形成可供裁决的提案；讨论可能性、按需核对已写事实不默认物化为待采纳项。已采纳正文自身是正式作品；派生整理按真实来源与派生职责处理，不把角色话语、叙述者认知、推断或模型摘要自动确认为客观世界事实，也不要求作者重新授权已明确完成的同一确定性效果。新文学选择仍需作者裁决。 |
| 候选交付 | 交付真实身份、原文、实际来源、明确可核定的写入对象/范围/效果及必要依据；讨论性内容不伪装成可执行操作。实际作者可查看、比较、修订或舍弃，不用选择方向冒充采纳。 |
| 修订与并行方案 | 同一实际派生链在当前决策视图聚合，保留所有原稿及独立裁决身份；两个独立分支仍可选择，不因同名/时间较新/模型建议而合并或自动舍弃。旧稿可读不等于旧执行方案可用。 |
| 等待与作品演进 | 应用仅维护可确定的当前目标、计划、来源和版本事实。确定性不适用的原动作不得继续直接执行；新增正文或其它正式事实即使不改变已引用对象，也可能带来语义未知。相关性/文学适用性由主 Agent 判断；不要求每次作品变化扫描全部候选或后台逐项调用模型。 |
| 作者采纳 | 统一采纳意图入口，根据下述条件直接执行、转入现主 Agent 协作或返回确定性结果。实际正式写入仍只有现作者裁决事务。 |
| 当前事项结束 | 实际采纳成功、明确舍弃、已证明同一目标/效果完成或原操作确定性不再可执行时，按真实结果收口当前待办；不会擅自判断内容等价、创意无价值或作者已放弃。作者暂缓是关注决策，不是文学否决。已采纳正式资产不因旧候选退役而撤销。 |
| 再次关注 | 历史候选保留原件及可验证的来源/裁决/退出原因，作者可比较或带回当前对话。原操作重新使用必须重新核定当前合法效果和授权，不能静默复活旧采纳动作或覆盖现正式事实。若原方案仍有效，不强制复制完全相同的新候选；若改变目标、范围、内容或效果，需形成新的明确方案及相应授权。 |

**用同一段书稿验证决策边界（2026-12-13 设计复核）**。先看作者要解决什么、这次回答是否需要作者授权改变作品、决定之后还留下什么。书里有人说“城里的钟倒着走”，可以确认此人这样说过。钟是否真的倒走、是否把传闻留作伏笔、是否改成全书规则，是不同的文学选择。查证和比较可以只在对话里交付。明确要求拟入档时，应交付可审阅的具体方案，或如实说明缺什么。明确进行书稿盘点仍受 [VS-00G §8](VS-00G-fact-completeness-and-provisioning-contract-pack.md#8-裁决记录2026-07-22-用户拍板--建议默认) 的档案提案、骨架字段建议和工作假定三类产出约束。不能靠“整理”等词触发或跳过盘点。

**核对实际效果。** 决定前作者应能判断拟写到哪里、记成什么、根据什么，决定后能看到具体变化，未选的写法仍可找回。内容相同而用途不同，选择仍可独立。同一次选择有多稿时，以实际修订关系和裁决回执组织比较与退出。作者点开哪一稿、哪个版本可以执行、哪件事已办完，都不能从标题、对话承诺或提示文案反推。新增设定类别不明时，应用没有依据将其升级为全书规则。具体处置见[本轮复核与待验项](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#从作者要做的决定复核采纳流程)。本次不新增状态、裁决入口或写入权限。

**设定的用途与写入（2026-12-13）**。普通提案和作者原句登记共用 `world_setting`。新增须明确 `category`，限全书世界规则、伏笔、剧情事实、风格规则、创作约束五类。原句登记把类别放入 `payload`，原话按实际来源选择。缺失或越界时返回 `setting_category_required`，不形成待采纳稿。已有未分类稿保留原件，可重新讨论，不补猜类别。作者采纳后按真实回执与档案核对。相同文字可以服务不同的文学目的。

**替换已有全书世界规则**。`replacement` 选择实际读到的全书规则及版本，只改内容，沿用类别、名称、标签和范围。原句登记使用 `payload.replacement` 与 `source_fields.content`。待决稿的目标已失效时撤下直写动作，拒绝旧请求，保留当时的版本与替换稿供重议。不得按同名、内容相同或提交先后自动裁决其他稿。详见[采纳卡](../ui/42-card-system.md)和[档案](../ui/43-structure-panel.md)。

**统一采纳意图与分流**。点击采纳表达对所选候选及已经充分展示的具体效果的作者意愿，不预授任意后续写入、历史修改或自动协调的权限。区分业务结果与系统执行异常：

| 路径 | 可依赖的依据 | 作者可观察结果 |
|---|---|---|
| 直接执行 | 确切候选及作者动作，已明确披露当前实际效果，必要目标/材料/结构/版本/授权均可核，且没有需要重新理解或协商的效果；已明确合法的作者直接操作不强制调用模型。 | 点击即以原唯一事务完成实际裁决并返回真实回执，无重复确认、无模型审批。已知且尚未披露的必要额外效果先明确授权，再在事务重核。 |
| 主 Agent 协作 | 原方案不能直接执行但作者意图仍可处理；需要重新理解、选择、求证或协调文学内容；或此前判断依据对当前作品的适用性未知。 | 以真实采纳意图及候选引用进入当前对话，显示为什么需要讨论，Agent 按需获取最新材料、询问、建议或形成新方案。原候选仍未采纳，实际写入另经作者对明确效果的授权。 |
| 确定性反馈 | 已有真实裁决/同一动作回执、完整确定性效果已满足、原目标/执行方式失效，或无合法授权/对象；不能以同名、标题、正文片段或版本先后来断言文学等价。 | 返回事实与可行后续操作，按真实退出依据更新待办；无关事项不动。需要重新利用的历史创意仍可进入对话。错作品/伪造动作等权限拒绝不得借转入 Agent 绕过。 |
| 执行异常 | 事务失败、并发变化、网络/回执不确定等。 | 不冒称成功；查真实事务/原回执及当前状态，按原幂等与恢复机制处理；不得将所有异常自动变成模型任务。 |

**分流依据的承重边界**：现 CreativeMaterialBasis 的实际观察绑定与 CreativeMaterialRepo 的局部版本核验，证明已选材料是否仍相同，不证明判断所需信息已穷尽。反例：候选在第五章提出，第一章和旧人物版本均未变化，后续新增九十五章可能产生冲突。不能直接以已选版本全通过、模型自报“安全”、时间较新、作品章数或无已知冲突授予跨阶段语义采纳资格。先审现有真实正式变更、裁决回执、对象及作用域版本是否能说明判断覆盖范围与后来变化；若不足，CP2 核定最小当前事实基线（不能由模型自报或仅取交付时钟），记录与真实判断及明确方案的关系，并证明在重新判断至事务提交间未发生使该方案资格变化的事实。具体基线载体、比较粒度、何种操作确属无需语义重新判断，须依据现役 producer/consumer 在 CP2 前核定，暂不冻结新字段或全书版本实体。不能证明仍适用时是未知，交主 Agent 重新判断，不把候选直接 INVALIDATED；仅执行条件可确定不成立时拒绝原操作。无关的确定性操作不因全书新增内容失效；无关变化不能靠刷新一个全书 hash 就宣称文学问题已解决。既不需要每次采纳通读全书，也不建设全局文学依赖图。已充分理解的明确作者选择允许有意的叙事变化，应用不得充当文学裁判。

**对话入口及退出**：沿 07 §2.5 的现主 Agent 输入、真实作者动作、目标/steer、问题回复和作用域约束；服务端核当前作品、会话与真实候选及动作来源，实际候选原件或可按需读取的真实引用须进入模型真实请求。转入对话不是失败后拼装一条假作者消息，不伪造已采纳事实、旧材料或新的写权限。已有活动 Run/未发送草稿/当前问题必须保护：按现新目标、调整当前目标或准备可审阅输入的真实选择处理，不隐式抢占或覆盖。重复点击/回执不重复开 Run；取消、失败或未作决定保留原候选/真实作者编辑，不能被解释为舍弃。重新判断原方案有效时可回到原候选的当前合法裁决入口（不自动采纳）；改变方案则用现候选派生和授权机制。不能以历史终态、旧动作或模型口头承诺替代当前权威回执。实际生产链路中 VS-04 已有 downgrade_to_dialogue 设计出口但未形成完整消费者；CP1 打通现 author_action/AdoptionService 与 AuthoringAgent，不另建 Agent、后台任务/采纳运行时或事务，不恢复退役历史协议。UI、档案与 Agent 当前/历史发现必须消费同一事实投影，不凭前端筛选暗造裁决。

**CP1 首个实际分流口径（2026-12-11）**：普通 accept 经现候选身份、实际 offered action、来源与正文候选资格后，若现正式读取证明同一确切章/场已有正式正文，则该 create 无法直接执行。此判断只证明原写入方式失效，不推断新旧稿文学等价；原候选不改裁决状态，不执行结构/正文写入。实际作者点击在当前可开启新目标且无未发草稿时，携带本次独立提交身份，通过原 AdoptionService 在事务结束后启动同一 AuthoringAgent；以明确标识的作者候选操作标签及 application scope 中的真实候选/来源回合/动作/章场引用和原因进入请求，原件仍由 read_prose_candidate 按需读取，不作为正式文学材料。复用现 submit_author/排他 Run owner，重传同一提交身份不重复开 Run，现活跃 Run 或未发草稿保留，暂只反馈需要继续讨论，作者可在适当时机再次发起；无隐式 steer。只有实际 Run 接收才返回 discussion_started，未启动返回 discussion_required，均不是采纳成功；其它错误仍沿原拒绝路径，编辑后采纳保留独立原值与后续协作义务。该首例不代签全部晚期语义适用性（CP2）、归档/历史恢复（CP4）或编辑后采纳协作，后续扩展复用同一入口。不新增表、状态机、Agent 类型或写权限。

**CP1 首例的作者编辑与重传补充（2026-12-11，前向口径）**：同场已存在正式正文的 create，普通采纳和编辑后采纳均沿同一确定性分流。后者先经现 editable_field/adoption_input 核实际编辑资格及非空内容，真实作者编辑值（保留原字节，不改写原候选）与原候选身份、动作身份及采用意愿共同进入已有作者提交记录和 application scope；可见对话历史区分候选操作标签与作者实际编辑内容，模型按需读取原稿及正式稿，不把编辑值或旧稿当正式事实，不将其自动当作全章替换授权。仍不允许在活动 Run/历史会话/非空主输入时隐式发起新目标；未开始时保留当前编辑器，不把 discussion_required 当采纳或关闭编辑。复用现 InteractionRepo.author_submission 的同作品同会话提交身份：已有真实转对话提交优先返回原接收 Run/turn（不再进入写事务效果），候选、来源回合、动作类型、动作身份或实际编辑值不同则拒绝 submission_conflict；同一身份与普通作者输入也不可互用。不重复开启 Run，不新增接收账本。新提交仍走原候选门和唯一权威写入事务；本切面只覆盖已确定同场占用的普通单 body create，不冒称其它候选晚期语义冲突或局部编辑已处理。

**CP2 首例：原执行资格不足但创意可重新讨论（2026-12-11）**。真实《雾渡》34份人物/设定待采纳原件均缺现行 material_basis，旧协议不能直接写入，也不能补造依赖。现 work-wide inbox 对确有原件、TENTATIVE 且原直接采纳动作被现规则收窄的人物/设定候选，提供明确「重新讨论」动作（discuss_candidate），不是新采纳许可；以真实 candidate/交付回合/现作用域生成动作，沿 AdoptionRepository 同一当前动作门、AdoptionService 与主 Agent 真实作者提交身份进入对话。取消、忙碌、输入非空、重复提交、错作品/动作身份按 CP1；不直接写 canon、不修改原件/裁决，不以讨论成功代签采纳。结构化人物/设定原件按需由现 read_archive(pending,target_ref=实际 artifact:ref) 分页供应，显式标记候选详情与真实原 payload/来源；其版本沿同一档案 read/version 机制，内容不是正式文学依据，不授 CreativeMaterialBasis 资格，不为旧协议构造可执行计划。作者可在讨论中确认已经成立的事实无需重提，或者形成有当前真实依据、明确效果的新候选；不自动生成、合并、采纳或舍弃。首例限实际34项所属对象，不造历史候选管理运行时，普通正文仍用现 read_prose_candidate。当前有执行资格的候选因作品演进而需要重新判断的基线另核现有权威变化事实；本首例不证明该能力已实现。

**CP2 第二个承重切面：判断时的正式正文变化依据（2026-12-11）**。先覆盖模型生成的跨作品语义人物/设定提案（含编辑后采纳）；应用不具备文学相关性裁判能力，故只识别判断前后可达正式正文事实是否改变。复用 ReadingProjectionRepo.position_snapshot 的实际可达卷章场顺序及当前已采纳 draft_id/revision，连同实际归属、卷章标题构造确定性 formal_prose_basis 指纹和有正文章数量；空位置、候选、会话、派生摘要不计入本基线，正文版本/归属/相对顺序改变则不同。它不是全作品语义版本，不覆盖人物、规则、大纲等其它未选事实变化，不证明模型读过全书或判断正确；这些范围须由现局部材料门与后续实际变化证据继续核定。无需增加表或通读全书正文。

在主 Agent 的实际请求准备开始（判断前）取得该基线，并通过 SessionHistory 现 canonical 追加及实际供给机制持久化 application scope 的正式正文变化证据；真实读取失败则明确 unknown，不能沿用旧值。只在当前 Run 第一次/实际值变化/原记录未在实际供给时追加，独立于主动 Base，不使它取代作品/目标/来源材料；旧版本允许按实际后继证据压缩，当前值不可被假替换。提案工具只从实际已选请求的当前 Run 真实 application scope 绑定基线和来源坐标，模型参数不提供该值；未真实供应则未知。不能在提案生成完毕后查询最新值并回填。该值只证明此时应用所观察的正文变化范围，必要材料仍按需探索。

原唯一采纳事务内核该候选身份、现动作、原作者来源、编辑资格及当前正式正文基线；对模型人物/设定，原基线与现值同则保留现局部目标/材料等全部门，缺失/不可读为未知，不同为变化，均不声称有冲突、不静默写入，按 CP1 同一真实作者意图进入主 Agent，保存原候选/编辑值。真实 author_verbatim 明确原文登记经原有作者来源与确定性操作核定，不因无关正文演进强制语义评审；正文及其它直接操作仍用各自现合法门。新候选需要真实判断时的证据及作者授权；不能刷新旧候选基线冒称重审完成。独立正反例：已选旧章/人物未变但新增后文、既有正文新稿/重排触发未知相关性；纯空章/摘要/未采纳项不触发；判断过程中正式内容再变仍在事务核；缺基线不当作当前；不新建任何语义冲突引擎或全书依赖图。后续再核其它正式事实变化及实际协作效果，不以此切面代签 CP2 全部。

**CP2 第三个承重切面：正式事实分域判断依据（2026-12-11）**。将上文仅正文的基线扩展为唯一 formal_context_basis（formal-context/v1），不保留并行候选基线或旧采纳协议。以同一现有 Repo 读事务取得可达正式正文、作品概况、当前已采纳人物、档案当前规则及伏笔/剧情事实、实际大纲设计；各自复用现位置稿件元数据、CreativeMaterialRepo 局部业务版本及 Outline.design_content，按稳定对象身份/实际有意义顺序归一比较。大纲仅含真实非空设计及其实际位置、标题、归属/归档事实，纯无设计空位置不进入；不读全书正文、不把候选、生成摘要、显示编号、更新时间、引用计数等运营/派生变化作为正式文学演进。现规则/伏笔范围与权威档案当前可见查询一致，不冒称覆盖尚未接入的所有时态记忆或世界事实。基线记录各域指纹及正文章数，比较产出具体 changed_scopes；缺任一必需范围/不可读是 unknown，不伪造已判断或已发现冲突。身份/已确认作者原文/确定性操作的现资格与局部门继续保留。对模型生成的跨域人物/设定，因应用无法证明新变化与提案无关，已知任何正式域改变时引回同一主 Agent 按需查证，原候选仍保留；不因变化自动失效/舍弃或让每个旧候选后台重审。只在真实请求准备之前取得并绑定真实已选 application scope（同作品同会话同 Run），现 canonical 更新及压缩后继原则不变。已知变化发生在模型调用中/裁决前由提交事务再核，不使用事后刷新代替判断。验收另含：旧章依赖仍匹配但未选人物/规则新增；新候选/摘要/空位置/排序展示不改变基线；同名不同身份及内容改动产生实际差异；多个域改变准确报告，缺域未知；真实已知直接操作与同基线合法采纳可继续。旧正文指纹仅作为本轮分域中的正文组成及既有证据，未持久化的新开发协议无需兼容迁移。当前首批范围仍是模型人物/设定；正文、纲要等其它候选的晚期语义资格、原生链路及重议后收口保留独立义务。

**CP1、CP2 作者原句与人物版本（2026-12-12，作者确认）**。保留 B47 的整个人物档案版本保护。原句修订提交后，同一个人的小传改变也会使原身份提案失去直接写入资格。按真实人物身份、原修订目标与当前文学版本核对，档案变化或原目标不再可核时，原件和原始对照仍在待定中，撤下直接采纳和修改后采纳，沿现有 `discuss_candidate` 明示原因。卡片与事务共用当前可用动作，旧点击不能写入或自动开讨论。作者明确重议才把原候选、原交付及目标变化事实带入当前主对话，原文按需查原件，绝不刷新旧基线或授权改写。暂放、恢复、舍弃和已经结束的事项遵循原规则。其他人物变化不影响该原句的局部资格。模型提案和作者编辑仍走原有正式事实核对。

**CP3 首个产生边界：需要裁决才形成候选，同一决策不重复物化（2026-12-11）**。现主 Agent 核心规则原“产出的所有正文、大纲、人物、设定和概况都必须提案”混淆讨论与写入提案，应收敛为：讨论可能性、查证和整理既有事实可在对话回答；只有实际需要作者决定是否写入或改变作品时才形成明确暂定操作，所有正式写入仍经原作者裁决门。已明确成立的事实不凭摘要或文本相似性自动登记，角色自述/推断不升级为客观事实。不得以压低候选数强制作者丢弃独立创意。主 Agent 负责语义判断，应用只消除可确定的重复物化：对模型人物/设定同一真实作者目标、完整且相同的实际判断依据、同类型同完整执行 payload 的重复提交，复用本次闭合工具组已有产物或实际供应过且现仍 TENTATIVE、来源精确匹配的旧回执对应原件；只返回真实 proposal_reused 回执，不创建新候选/新交付/采纳。当前目标由真实已供应作者消息和当前Run/goal.source_ref确认，不从标题/相似文本推断；缺目标、缺依据、独立目标、材料/写入效果改变、旧候选已决不得按此机制合并。按真实回执及同一源记录核查，优先复用现 pending候选/author_registration 模式与现 proposal_receipts 及同作品同回合查询，不新增去重账本。相同目标下确需区分两个独立方案应有不同实际内容/效果或由作者发起新目标；不跨目标静默消除独立创作。复用仍是待采纳，绝非正式事实，不将模型说明当授权。

**连续采纳反例与取舍**：一组人物/设定候选基于同一旧正式状态产生，先采纳一个可能改变其他候选的适用性，现分域门会对后者报告变化并转对话。不得仅因同一批次就自动宣布其它提案兼容，也不得仅刷新旧基线冒称已重新判断。首选减少不必要提案；如需处理多个关联方案，主 Agent 可在同一真实作者讨论中分析相互影响，保留真实原件、当前事实和作者选择，后续核明确关联裁决是否需要组合表达，而非机械为每项另建任务。组合裁决与复用已复核原方案仍须 CP2/4 对实际授权、证据和恢复语义另行核定，不在 CP3 首例提前新增批量采纳机制。已有原生跨阶段与同批连续裁决实验未签；不以去重测试代签文学语义或 CP2 完成。

**CP4 首个退出与分组切面（2026-12-11）**。保留原 inbox.pending_adoptions 的真实 TENTATIVE 记录集合与 resolved_adoptions 裁决集合，不把关注投影冒称裁决状态。AdoptionRepository.inbox 在同一读事务消费真实交付及正式可达稿件元数据，提供每份候选的 decision_group_ref 和仅有确证时的 attention_reason。修订分组沿真实 revision_of 逐级追溯，校验原稿身份、来源会话/回合/工具回执、原正文 hash 与不变的实际写入计划；无充分关系证明、同标题或同章号均不合并。分支稿在组内各自保持可选择，默认不替作者选择最新一稿。对确切同章同场 create 且已有正式 draft 的 TENTATIVE，原创建动作无资格，attention_reason=prose_creation_target_occupied，退出当前决策计数但保留原件、原裁决状态。历史参考卡片由同一后端事实投影提供明确非写入 discuss_candidate（保留原合法舍弃），不是把 accept 换名；事务按当前占用及真实来源重核新动作，若占用事实变化则拒绝原讨论动作而不转写入。已交付的 accept/edit_then_accept 仍由 CP1 原入口重核实际资格，不能覆盖作者已编辑输入；历史参考稿的进一步编辑通过对话形成明确方案。独立拟创建章场及尚未核定的其它语义变化不因此退出。投影按当前真实事实重新计算，不自动写 INVALIDATED/SUPERSEDED/ARCHIVED，不自动删除或恢复旧协议。档案当前决策区按后端 group_ref 聚合，历史参考折叠保留原件及重议入口；对话历史保留原交付身份、裁决和提示。初始导航与顶部角标使用当前不同决策组数，同时 Agent 的 pending 目录仍可发现所有未裁决原件，标注历史参考/实际组及来源，优先当前，不假装多个版本是多个独立决策。此首例不代签作者主动暂缓、其它候选原操作失效、文学等价或重议新旧方案自动收口；它们需真实证据/授权，不从标题、时间、年龄推断。

**CP4 第二切面：作者主动暂缓与恢复（2026-12-11）**。作者对单个真实候选显式「暂缓」或「恢复」，仅改变关注选择，不改变原件、文学裁决、执行依据或作者授权。复用 InteractionRepo 现 system/audit_event 作者动作记录，以同作品、确切交付来源、原候选身份及上一实际关注回执绑定新动作，唯一 AdoptionRepository 事务核定并提交；最新真实关注选择由同一收件箱投影读取，不修改候选原始 payload/采纳状态，不引入新表、第二运行时或状态机。相同当前动作重传复用真实回执，过时动作不得逆转之后的选择；错来源/非活动会话/无当前动作拒绝，不调用模型。暂缓的候选仍 TENTATIVE、原合法决定可用，退出当前决策计数并单列暂缓区；恢复只取消暂缓，原材料、目标和事实资格仍由现采纳门重新核定。已确定失效的历史参考优先于关注选择，不因为恢复而重新授予写入资格。按候选粒度授权，同一修订组尚有未暂缓版本则仍有当前决策，新交付版本不自动继承旧稿选择；不按日期/模型判断自动暂缓或恢复。工作台历史卡、档案与 Agent pending 目录共享真实选择和原件，不把关注事件当文学事实或假裁决。真实重新讨论或生成新方案本身仍不完成旧事项；下一切面核真实新旧关系和作者实际关闭授权，不能以自动舍弃、猜测语义等价或采纳后刷新旧依据代替。独立验收包括暂缓后原状态/依据/原件不变、跨会话投影一致、重传不重复记录、过时动作拒绝、恢复保留现资格、兄弟稿/新稿不受影响、已裁决候选不能重新暂缓。

**CP4 第三切面：作者确认以已采纳方案结束原事项（2026-12-11）**。首例限可真实读取的正文、人物及设定候选。新方案交付时应用仅记录实际 selected RequestIR 中同作品/会话/Run、同本次真实初始作者重议目标及 application author_adoption_intent 的来源绑定（reconsideration_context）；不信任模型自报，不因同名/同章/同回合或后继 steer 猜测替代关系。该上下文只证明提案产生于重议，不证明新方案已解决原事项，不改变修订组、不自动合并或结束原件。作者先沿现唯一事务采纳实际新方案，再在原候选卡片选择「以该已采纳方案结束原事项」。后端投影仅对原仍 TENTATIVE、实际新稿已有真实 committed_action 采纳回执、来源绑定与原候选记录及同作品真实作者提交完全匹配的关联方案提供 close_candidate 动作；每个方案单独显示标题与真实交付时间。当前动作 ID 绑定上一关注回执及确切新稿/裁决回执，唯一事务重核同源资格与作者实际所选方案；非写入的关闭动作复用现 author attention 记录（含所选方案与正式裁决引用），不新增表/裁决状态、不修改原候选/新方案正文。没有采纳回执、缺来源、仅生成候选、错绑、失败、取消或作者未选择，不提供关闭或不成功；不能据此静默结束其他备选。关闭后原件保持 TENTATIVE 及真实历史参考，明确 author_resolved_by_successor 与实际后继回执，不再出现旧直接采纳动作；原先已交付的写入动作不能绕过关闭。再次关注通过明确非写入重新讨论形成当前方案，不自动复活旧写入。该事件不是文学事实/采纳/舍弃；不强制新增方案即关闭旧事项。跨会话、重传、过时操作沿现关注记录/事务。旧历史缺该真实新协议来源时不补造自动关系。两个阶段的明确作者操作是当前产品取舍，不新增组合采纳事务。验收以实际候选/提交/裁决绑定、原件和独立备选保全为准，原生验收差额保留。

重议来源和字句来源是两件事。现有三类提案在重议中确实新交付时，无论提案取自作者逐字原话还是助手拟稿，都只按本次实际供给的同一重议目标绑定来源。逐字登记仍独立校验原作者消息与选段。复用已有候选不重写来源，历史未绑定的不补关系。此处仅恢复作者在新方案采纳后明确结束原事项的选择，不追加写入许可。

**CP4 同章竞争稿（2026-12-13）**。采纳一稿会改变目标章的正文版本。追加、全章替换、局部修改和排版都依赖提案时的章对象与 `base_hash`。与当前正式章版本无法匹配时，收件箱和裁决事务共用现行目标核对。撤下直接采纳、修改后采纳，提供 `discuss_candidate`，注明 `prose_base_changed`。旧点击不得写入或代发讨论。原操作退出，创意仍由作者决定，保留原件、分组及暂缓选择。正文变化不能证明另一稿已解决原事项。已明确结束、同场创建目标已占用仍按各自规则显示。

作者主动重议时带原候选和目标章身份，主 Agent 可经 `read_prose_candidate` 查提案时的原文、修改项或排版预览，经 `read_chapter` 另查当前正式章。排版预览仅供对照，不能据此修订整稿。新方案应根据当前正式章形成，应用不替旧稿改基线。是否采用、如何接续由作者与模型讨论，采纳与结束各凭其真实回执。

**写到一半换了正式稿（2026-12-13）**。作者正在改另一稿时，旧稿的写入资格可能随当前章变化而消失，作者的改句仍有讨论价值。沿原稿真实 `discuss_candidate` 动作，仅当服务器核定 `prose_base_changed` 且原交付确有修改资格，允许显式带上该稿的 `edited_content` 或对应局部 `edited_items`。共用原修改范围、逐项身份与内容校验，以 `author_edit` 进入真实作者提交和本次讨论，缺少编辑值时仍只讨论原稿。重议不授权执行任何写入，不刷新旧依据，不改变原件。失效的采纳按钮仍拒绝。原件、正式稿、作者手改各有来源，模型负责比较和另拟，作者决定是否写入。

工作台在同一作品内按原稿身份共用未提交的编辑值。暂时离开档案、切换面板或刷新动作，不应丢掉改句。创作进行中不抢占当前目标，主输入有草稿时不覆盖、不代发，结束后也不自动重试。仅明确取消、实际裁决或确认同一编辑已交给对话时消费这份编辑。跨应用重启不承诺保留尚未提交的编辑。

**人物与设定在决定前说明变化（2026-12-13）**。模型拟稿后正式作品发生变化，是否影响文学内容仍需讨论。收件箱在同一快照核定原采纳意图的实际走向。在仍可表达 `accept`、`edit_then_accept` 意图的动作上，用已有 `discussion_reason` 标明 `formal_context_basis_changed` 或 `formal_context_basis_unknown`，同时给出实际 `changed_scopes`。模型和作者均可见这次仅能讨论。点击原样携带讨论限定，事务重新取事实。即使提交前作品恢复原样，也不得将一次仅讨论的选择升级成写入。此前正常采纳按钮遇到更新时仍按原事务转讨论。已无目标资格、原句登记以及直接采纳各循其原路径。

新会话初始概况以 `pending_decision_groups` 标示当前待处理决策组数，与工作台角标同源。暂缓与历史参考仍按份计。待采纳目录逐份列出原件、真实 `decision_group_ref`、关注选择及可用动作，同组多稿各自可读。

**非目标与优先级**：不把待采纳数量归零作为验收目标；不定时自动舍弃、不按年龄撤销创意、不主动批量采纳、不复活旧候选执行协议、不自动改写相关正式章节、不引入文学自动审核引擎。批量整理及暂缓的具体操作须有真实作者需求、明确实际结果和合法恢复路径；批量采纳暂不优先。真实已存在的材料/目标安全门与作者直接保存权保留。待定实现按 P1 CP 分步证明，不以冻结文字代签实现或原生验收。

## 1. Scope

VS-04 只证明 candidate selection 到 adoption boundary 的最小闭环：

```text
ToolResult / tentative artifact
→ CandidateSet
→ TurnResult candidate card
→ AuthorActionInput choose_candidate
→ Orchestrator re-gate
→ AdoptionDecision
→ adopted state or confirmation / rejection
→ ProjectionHint
→ DecisionTrace / StateTrace
```

VS-04 不冻结完整 UI view model，不定义数据库 schema，不实现真实 production write，不定义最终 projection read model。

---

## 2. CandidateSet 最小 Schema 草案

CandidateSet 是给作者选择的候选集合。它不是 adopted state。

| Field | Type | Required | VS-04 rule |
|---|---|---:|---|
| `candidate_set_id` | string | yes | 稳定 id |
| `turn_id` | string | yes | 来源 turn |
| `source_refs` | array | yes | ToolResult / MicroPlan / tentative artifact / memory refs |
| `candidate_type` | enum | yes | `direction` / `setting` / `outline` / `draft_fragment` / `revision_option` |
| `candidates` | array | yes | 至少 1 项 |
| `stability` | enum | yes | VS-04 默认为 `tentative` |
| `selection_policy_ref` | string | yes | 选择规则或互斥关系 |
| `adoption_policy_ref` | string | yes | 是否需要 confirmation / gate |
| `trace_ref` | string | yes | DecisionTrace 或 ToolTrace 引用 |

Candidate item subset:

| Field | Required | Rule |
|---|---:|---|
| `candidate_id` | yes | set 内稳定 id |
| `summary` | yes | 作者可理解摘要 |
| `content_ref` | yes | 内容引用，不要求内嵌全文 |
| `origin_ref` | yes | 来源工具、Planner 或作者输入 |
| `risk_hint` | yes | `low` / `medium` / `high` |
| `adoption_target_ref` | no | 若可采纳，指向候选写入目标 |

规则：

1. CandidateSet 可以进入 UI card，但不代表 durable selection 一定 open。
2. Candidate item 默认是 tentative。
3. Candidate item 不能被 UI 直接写成 project canon。

---

## 3. AuthorActionInput choose_candidate Subset

VS-04 只冻结 candidate selection 所需的 AuthorActionInput subset。

| Field | Required | Rule |
|---|---:|---|
| `input_id` | yes | 稳定 id |
| `source_turn_ref` | yes | 产生 candidate action 的 TurnResult |
| `action_id` | yes | 必须来自 AvailableAction |
| `action_type` | yes | VS-04 使用 `choose_candidate` |
| `candidate_set_ref` | yes | 被选择的 CandidateSet |
| `candidate_ref` | yes | 被选择的 candidate |
| `behavior_ref` | no | 若存在 durable selection，必须引用 |
| `payload` | yes | 可包含作者备注或 adoption intent |
| `idempotency_key` | yes | 防重复选择 |

规则：

1. `choose_candidate` 表达 selection intent，不表达 adoption success。
2. stale / invented `action_id` 必须被拒绝或恢复。
3. selection 后必须回到 Orchestrator gate。

---

## 4. AdoptionBoundary 最小 Policy

AdoptionBoundary 决定 candidate / ToolResult / tentative artifact 是否能成为 adopted state。

Required gate facts:

| Fact | Rule |
|---|---|
| target clarity | 必须明确写入对象和范围 |
| source provenance | 必须能追到 candidate / ToolResult / author action |
| authority | 必须通过权限检查 |
| confirmation | 高风险、production write 或覆盖动作必须满足 confirmation policy |
| freshness | source turn / action / state snapshot 不能 stale |
| conflict check | 目标状态不能和当前 canon 冲突，除非走 revision |
| trace readiness | production write 前必须准备 StateTrace / DecisionTrace material |

AdoptionDecision subset:

| Field | Required | Rule |
|---|---:|---|
| `adoption_decision_id` | yes | 稳定 id |
| `turn_id` | yes | 当前 turn |
| `source_action_ref` | yes | AuthorActionInput 或 system action |
| `candidate_ref` | yes | 被评估 candidate |
| `target_ref` | yes | 写入目标 |
| `decision_type` | yes | `adopt_tentative` / `require_confirmation` / `reject` / `downgrade_to_dialogue` / `fail_with_recovery` |
| `adopted_state_ref` | no | 只有实际采纳后存在 |
| `state_trace_ref` | no | production write 或 adopted state 必须存在 |
| `reason_codes` | yes | machine-readable reasons |
| `projection_hints` | yes | 仅在 adopted state 后可要求刷新 |
| `decision_trace_ref` | yes | DecisionTrace 引用 |

规则：

1. `candidate_selected` 不等于 `candidate_adopted`。
2. `ToolResult.state_delta` 不等于 adopted state。
3. production write 必须有 StateTrace。
4. confirmation satisfied 后仍要重新 gate。
5. adoption failure 必须产生 TurnResult，不允许静默丢弃。

### AC01 采纳授权生命周期（2026-11-28 作者确认）

普通保存与编辑保存使用同一采纳 gate；编辑后的完整实际内容先形成候选材料再判断，不能绕过同名/别名、元泄漏、契约/基线/冲突。明确披露的实际 scope/effect 不仅因重复点击获得授权；已知必要裁决必须说明所有当前实际风险。确认打开时持久化当前候选的真实待采纳快照（含本次作者编辑的完整值）与独立 Behavior 身份，原生成记录保留；该快照不是 canon。确认只消费真实当前开放行为及其 offered action，重 gate 对同一份材料与已披露风险核对；风险或依据变化不扩大授权。取消保留该待采纳材料，由取消结果重新开放现有 accept/edit/discard 的新来源与幂等身份（同一 artifact，非新候选实体），旧卡片不再授予动作。新作者请求与旧请求重传不同。必要确认的决定、真实效果、正式结果/trace/receipt 在现 AuthorActionCommit 短事务提交，复用已有唯一 behavior 消费约束；不创建模型 run 或多窗口协调机制。已闭行为的历史回执不复活 active。确认或取消未提交时，不宣称成功；保留已核实的作者编辑内容。旧草稿的历史内容、来源与真实作者数据不得覆盖或删除。非采纳确认仍由原受理机制负责。实际产品场景验收以单窗口真实入口为准。

**AC01 / Q1c 一次充分授权**：仅对已存在的 memory-backed 修订（world_setting / world_rule_seed / style_rule_seed / constraint_seed），作者在现保存入口看到真实被替代设定、当前候选及旧版保留效果后明确保存，已完成该替代授权，无需因替代动作本身再确认。服务端从持久 resolved entry 核对 revision_of、supersedes_ref、artifact 类型和实际 memory/mutation 来源；目标须仍是同作品有效记忆（CONFIRMED/STABILIZED），过期或错绑走现失败裁决、零写入，不把二次确认当作纠错授权。现短事务中旧记忆退为 SUPERSEDED、新记忆生效，与结果/回执/trace 一起提交；保留同名、元泄漏、高风险等独立实际裁决。无真实源绑定的旧覆盖不自动降级为一次授权；不新增记忆版本机制或新动作类型。

**Q1C 现役前向实施（2026-12-10）**：首例限同作品全书无时间窗 WORLD_RULE 的完整内容替代。沿当前 `propose_world_setting` / 作者原文登记的同一目标准备和 `world_setting` 候选，显式 `replacement` 引用本次真实 `read_archive/rules` 已完整供给的 observation_ref + memory source_ref；普通新增没有该参数，目标不明不得猜造。应用从实际材料绑定取得当前材料版本、真实旧条目及原内容，不接受模型自报旧值/版本；候选展示旧内容、新内容和替代效果，沿原 accept/edit_then_accept/discard，一次明确采纳即足够。现作者 immediate 事务再次核对同作品仍有效的同一目标版本，退旧立新、双向替代及裁决 effect 原子提交，保留原条目与历史采纳事实；只改内容，原作用域、名称、标签及其它记忆策略不被替换操作隐式改变。已有材料资格检查和档案有效状态过滤继续生效，旧观察不冒充当前事实。当前仅实现已确认的全书世界规则替代，不恢复旧 `revision_option`/Behavior 确认或历史候选转换，不纳入其它对象及时间有效期管理。

**B47 现役人物修订（2026-12-10，作者确认实施）**：人物主档案稳定身份不变。`propose_character` 和 `register_author_content` 的人物入口无 revision 表示明确新建；修订必须提供 `revision` 的实际 `read_archive/characters` 完整供给 observation_ref/source_ref，复用 CreativeMaterialBasis；应用绑定真实目标和材料版本、旧字段值并形成明确 create/revise 候选，不能按名字隐式更新或在目标失效后转新建。修订仅携带作者要求的 name/role/narrative_role/summary/aliases 字段，缺省不变、明确空值才清除可空字段；真实当前值和新值完整披露，一次采纳授权。现 summary 编辑仅在修订明确包含 summary 时可用，不扩展修改范围；原文选择沿 Q3C 保真。实际人物材料含叙事角色，版本摘要覆盖五个可修改字段及身份，沿现唯一裁决事务核定基线，旧基线失败零写入，当前人物更新与实际裁决同一事务提交，不新增版本表、字段级自动 merge、全局冲突中心或旧协议兼容。不同候选仍可独立保留及舍弃；B48 的实际同名语义/无变化场景独立验收，不为猜测恢复旧机制。

### 4.1 BIZ-06 已有候选操作补充（2026-10-18）

对话中明确修改/放弃的请求按 ADR-0027 D5 绑定实际 pending_artifact_ref。
修改经既有工具生成新的 tentative，原稿保留；放弃只关闭目标候选，不写作品事实。
新稿记录 revision_of 和独立的 registration_source_ref，Provider 内容来源不变。
同来源还有待采纳或已采纳版本时不能重新登记；全部放弃后可创建新身份的候选。

`edit_then_accept` / `modify_draft` 的保存分支要求作者编辑的完整 `edited_content`；
只有修改要求而无完整正文时拒绝，不允许把修改要求附加到原文冒充修订结果。
保存、编辑、放弃在执行前读取当前持久待办；目标已处置或会话已失活时拒绝旧动作。
前端保存失败保留编辑全文与弹窗，只有真实 accepted 回执才关闭。页面验收见
`q1b-candidate-lifecycle` 和 `q1b-candidate-stale-modal`。

---

## 5. ProjectionHint 最小 Schema 草案

ProjectionHint 告诉 UI 哪些 read model 或视图应该刷新。它不是写入授权。

| Field | Type | Required | VS-04 rule |
|---|---|---:|---|
| `projection_hint_id` | string | yes | 稳定 id |
| `turn_id` | string | yes | 当前 turn |
| `projection_ref` | string | yes | 需要刷新的 projection |
| `reason` | enum | yes | `adopted_state_changed` / `candidate_superseded` / `artifact_updated` |
| `source_state_trace_ref` | string | yes | 必须指向 adopted state trace |
| `source_decision_ref` | string | yes | AdoptionDecision 或 OrchestratorDecision |
| `priority` | enum | yes | `high` / `normal` / `low` |
| `stale_strategy` | enum | yes | `refresh` / `show_stale_notice` / `retry_later` |
| `trace_ref` | string | yes | DecisionTrace 引用 |

规则：

1. ProjectionHint 只能来自 adopted / closed state fact，不能来自 candidate selection intent。
2. UI 可以刷新 projection，但不能根据 hint 写状态。
3. Projection refresh failure 不能回滚 production state。

---

## 6. TurnResult Truthfulness Rules

| Situation | TurnResult may say | TurnResult must not say |
|---|---|---|
| candidate presented | 有若干 tentative 候选 | 已写入项目 |
| candidate selected | 已收到选择，正在审查是否可采纳 | 已采纳 |
| confirmation required | 采纳前需要确认对象和影响 | 确认已满足 |
| adoption rejected | 当前不能采纳，并说明原因或替代路径 | 部分写入已完成 |
| adopted | 已采纳并可刷新相关投影 | 未经 trace 的生产事实 |
| projection hinted | 相关视图应刷新 | UI 已经完成写入 |

---

## 7. Proof 草案

| Proof | Expected assertion |
|---|---|
| candidate not canon | CandidateSet created 后 project canon 不变 |
| selection not adoption | choose_candidate 只产生 adoption evaluation |
| stale selection rejected | stale / invented action 不写 state |
| confirmation before production | 高风险或 production adoption 进入 confirmation |
| ToolResult not adoption | ToolResult.state_delta 不直接写 adopted state |
| adopted state traced | adopted state 必须有 StateTrace / DecisionTrace |
| projection hint not write | ProjectionHint 只触发刷新，不授权 UI 写入 |
| TurnResult truthfulness | 文案区分 presented / selected / adopted |

---

## 8. ADR-0010 and ADR-0016 Acceptance Review

ADR-0010 can enter Accepted because this pack provides the VS-04 adoption boundary, adoption decision and state trace requirements.

ADR-0016 can enter Accepted because this pack provides the minimal ProjectionHint schema and UI write boundary.

Acceptance does not authorize code. It only means VS-04 has stable design inputs for a later implementation plan after user approval.

---


## 章级分段计划采纳（ADR-0029）

**2026-12-12 B90 现行契约**：旧独立 `prose_formatting_plan` 已退役；同一 `prose_fragment` 的 `mode=format_only` 绑定实际章 `base_hash` 与本轮 `line_break_changes`，`formatting_preview`/`preview_hash` 由应用派生，不能冒充模型原文。现 `AdoptionRepository` 只授予 accept/discard（及原注意力动作），不授予 edit_then_accept；重新分段由对话产生新计划。原 `ProseRepository` 在同一作者裁决事务内重读、重算实际分隔、核预览原字节及 hash、只写变化场的新 Draft 文档版本；无变化/过期/预览差异拒绝。保留同场身份、历史原稿、未选字节、非换行字节、幂等、后续同源摘要/搜索/阅读。候选卡片以现正文卡展示明确“排版预览（应用生成）”，不复制说明为作品正文；不建新卡型、采纳状态或写口。下文旧类型仅历史语义。执行及完整原生/实模证据归 B90。

`prose_formatting_plan` 使用 `adoption_effect.mode=format_paragraphs`，绑定 chapter_ref、完整
covered/expected_base_versions、source_hash、模型 line_break_changes 及 preview_hash。
事务重读当前 canon、核验全部覆盖版本/源hash、重新应用计划并核对预览hash，再同章替代旧稿；
任一步失败零写入。说明不进入正文/MemoryItem，旧稿保持历史，摘要从新完整章读取。
模型字段与机器预览分别保留来源；具体语义见 [ADR-0029](../adr/ADR-0029-prose-formatting-plan-v3.md)。

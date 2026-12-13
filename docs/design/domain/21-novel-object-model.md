# Novel Object Model

> 状态：v3 体系领域层 · 当前权威（领域细节）。归 v3 治理、服从 v3 原则（见 `docs/design/README.md`「整合原则：以 v3 为主体，吸取 v2」）；标题/历史中的 v2 仅为来源标记。
>
> 角色：`docs/design/domain/20-novel-domain-overview.md` 的对象模型展开文档，并依赖 `docs/design/foundation/00e-architecture.md`、`docs/design/06-memory-context-and-trace.md`、`docs/design/05-turn-behavior-and-state-model.md`。
>
> 目标：定义 v2 小说层的对象体系，包括主结构对象、资产对象、连续性对象、风格对象的分组方式、身份规则、归属关系、引用规则、锚点规则和生命周期边界。

---

## 1. 文档定位

本文回答 8 个问题：

1. 小说层到底有哪些核心对象
2. 这些对象应如何分组
3. 对象 id、归属、父子关系如何表达
4. 对象之间应该用什么引用规则，而不是任意内嵌
5. 哪些对象是主结构，哪些是资产，哪些是派生物
6. 哪些对象会进入阅读投影，哪些只存在于工作台内核
7. 对象生命周期与状态边界如何定义
8. 哪些对象必须支持 revision、anchor、summary、adoption

本文不负责：

- 每个对象的完整字段全集
- 连续性对象的细节规则
- 风格对象的细节规则
- intent 的参数表

本文只冻结对象模型的骨架。

---

## 2. 设计目标

### 2.1 对象模型必须服务长篇连载

对象模型不是为了数据库好看，而是为了支撑：

- 长程记忆
- 连续性维护
- 长跑创作
- 阅读投影

### 2.2 对象模型必须分层

如果把：

- work
- chapter
- foreshadowing
- style_sample
- checkpoint
- reading projection

全塞进一层，会很快失去边界。

因此小说层对象必须分组、分维度。

### 2.3 主结构与派生物必须分开

例如：

- `draft` 是主创作对象
- `chapter_summary` 是维护对象
- `reading_projection_root / toc / chapter / reader_recap` 是投影对象族

它们不能混成“都是文本”。

### 2.4 对象关系必须稳定而克制

默认原则：

- 跨对象用 id 引用
- 深层嵌套尽量避免
- 派生信息不要写回源对象

---

### 2.5 领域对象的行为与组件边界（2026-12-11 前向设计）

承接[愿景 §2.6](../00-vision-and-engineering-roadmap.md#26-架构元原则领域对象能力封装与结构保真2026-12-11-作者确认方向)及现深模块原则。组件是数据、合法行为和不变量的责任边界，不等于一表一类、一类一进程或新增 umbrella app。现架构保留：domain 纯值与行为；application 合法用例与材料供给；persistence 权威事实及事务；common 纯交互契约；agent 路由/执行；web/frontend 消费投影。对象自身不执行跨对象 IO，不把所有职责塞入 Ecto schema 或一个文档对象。

| 领域能力 | 已核现主要 owner / 消费者 | 目标内聚行为及本轮取舍 |
|---|---|---|
| 作品结构 | WorkStructure、StructureProposal、WorkStructureRepo、ReadingProjectionRepo；档案/目标/阅读 | 保持真实卷章场及位置身份、挂接、移动、排序、空/未知位置、合法变更；不把文学场景强制等同物理 Scene，不在模型材料中重复解释位置 |
| 正文稿件/文档 | Draft.content 字符串、ProseText、ProseRevision、ProseCandidate/Creation、ProseRepository；候选、阅读、搜索、摘要、导出 | 收敛实际文档结构、原文、顺序、局部合法编辑、版本及范围的组件；不维护平行纯文本权威，先核现消费者再定字段 |
| 大纲规划 | Outline、OutlineProposal、OutlineRepository；outline tool/目录/章设计 | 复用 design_content、node_specs、patch，保留 owner/node/顺序/局部版本；render_design 是展示，不是文学材料真源 |
| 人物与叙事资产 | Character/MemoryItem、WorkArchiveRepo、CreativeMaterialRepo、AdoptionRepository；人物/设定提案、证据 | 身份、作者确认业务字段、合法修订、适用范围及局部版本归现实体与能力；不因字段文本化新造资产模型 |
| 作品概况 | Work、WorkRepo、WorkArchiveRepo；profile 工具/界面 | 供真实属性、版本和明确变更，不先渲染为标签和值 |
| 候选与创作决策 | ProseCandidate/OutlineProposal 等、CandidateVersion、CandidateLineage、CandidateAttention、AdoptionRepository/InteractionRepo、AdoptionService、前端 candidateDecision 与各卡片组件 | 版本核对真实交付、手改与采纳凭据，关系对象区分实际修订路径和比较组，关注选择对象核定每稿的动作和重传。事务与身份留在持久化边界，展示模型消费实际可用动作。关注不改变文学裁决，比较不改写来源。 |
| 事实维护与阅读/导出 | ReadingProjectionRepo/Service、WorkArchiveService、ExportDocument/Service | 正式版本供阅读与导出，归纳保留来源。写后自动章摘要已退役。[作品变化任务队列](25-maintenance-hooks.md#作品变化任务队列)只承接待核对的工作，任务状态不决定作品内容或待选数 |
| 材料读取与历史 | WorkArchiveService、CreativeMaterialBasis、SessionHistory、MessageCoverage；AgentTools/证据 UI | 对象级内容、来源、版本、覆盖、历史定位；重构过早文本化及逆向消费，不新增领域对象基类或材料库 |
| 模型请求与通信 | RequestIR/Observation/Scope、SessionHistory、Projection、Provider Execution/InferenceParams/HTTP | 沿 VS-00L §4.1 收敛 App 已准备业务信息与 API 传输，Provider 不依赖 domain；序列化不决策 |

**正文文档边界**：作品结构(Work/Volume/Chapter/Scene) != 文档结构(段落、显式分隔、真实需要的内容块/行内样式) != 原文字节。Draft 仍归真实 Scene，以现 revision/采纳承接正式稿件，文档是其内容值；不默认每段成为独立业务实体或新表。首个必要能力：普通段落与显式分隔/换行独立表达，稳定可寻址的编辑范围。修改段落文字不得意外改变相邻段落、顺序、场归属、分隔、其他样式及非目标原文；只有明确拆分、合并、插入、删除、移动等操作才改变相应结构，受实际作者意图、候选/事务保护。以 B90 和《雾渡》第五、六章局部修订丢 LF 为实际反例。现 ProseRevision.segments 是源版本限定的文本操作区间，不自动成为稳定文档块身份。书信、诗词、题记、行内样式按真实需求逐项核定，不能强制文学语义标签、将 Markdown 字面量或推断自动升级为文档结构。原文字节和已确认结构均需保真；S3b 已确定首版文档存储及版本语义，其他类型、独立块身份、编辑器或导入格式不预设。具体切面同步查搜索、字数、摘要、阅读、候选、证据、直接作者操作、导出，避免仅更换存储类型再产生字符串往返。

#### S3 正文文档能力：首个真实编辑纵切与存储收敛

S3a 开工前代码审计：Draft.content 是 Scene 所属稿件唯一持久化正文，ProseCandidate 单正文候选 body 同样为字符串；ProseRevision 把每行末 LF/CRLF 放入可编辑区间，模型改字时不得不重写边界。ProseRepository 采纳沿现真实稿件版本/事务重算，ReadingProjectionRepo 的 current draft/presence/word_count/章哈希，ProseSearchRepo 的实际正文索引，ChapterSummaryRepo/Maintenance 的版本和正文来源，ExportDocument 的阅读投影，现正文候选卡片及 B101 作者直接操作均是后续存储切换的真实消费者。ProseText 已拥有存在性与场间纯文本阅读投影，继续保留该职责；不是文档编辑 owner。旧 ProseFormatting/Writer 已退役（B90 CP0），不恢复平行引擎。

S3a 首个纵切：新增必要的纯值文档能力 ProseDocument，内部有序内容块与实际 CRLF/CR/LF 边界块，保留全部原文字节，不推断文学角色、不解析 Markdown，不等同作品卷章场。Draft/候选现文本仅作为此阶段唯一持久化编码，在现读取/写入边界无损导入导出，不额外保存一套事实。ProseRevision 负责源版本限定的定位、读取、实际范围与跨场保护，操作委托文档能力。模型实际 segments 明确 kind=text/line_break/scene_separator；text 与 line_break 各用新的真实局部 ref（tN/bN，按同源顺序分配，仅对本次实际完整供给及同 base_hash 有效，不是跨版本稳定 ID），合成场间 separator 无 ref。旧 sN 不再是现役编辑坐标；历史正文与已交付候选原件仍可查看，旧局部替换不得按新坐标执行，不改其历史原件。候选单正文 body 的读改与正式章局部修改使用同一文档操作。

明确 item.operation：replace_text 仅选择同一稿件内连续文字区间，替换非空文字，不含 CR/LF，不选择或改变边界；删除文字至空、跨段改写、插入/删除/替换 CR/LF 时必须显式 replace_range 并选择真实连续区间（需改变已有边界时显式选择其 bN），未选内容/场归属完全不变。正式稿件不得被局部操作清空；正式纯分隔操作可改分隔而不要求重写文字。作者原文登记同样明确操作元数据，实际原文字节仍由既有来源机制复制。现候选/作者裁决/事务保持，预览派生 before 及真实 operation，采纳重新核真实范围。作者编辑后采纳沿原选择和 operation，不能用 text 操作隐式改变结构；需要改变操作类型则走现对话重议。B90 的“只排版不改字句”仍需独立确定性分隔计划与预览/事务验收，不以 replace_range 文学重写代签。新操作语义及引用命名不兼容旧坐标；不改已正式稿件、源哈希与未受影响的单正文候选。

#### S3b 权威文档存储（2026-12-12，实施设计）

本切面核实现役 Draft 生产写口只有 ProseRepository；ReadingProjectionRepo 唯一选择已采纳稿件及其位置，WorkArchiveRepo 消费目录/字数，ProseSearchRepo 消费同一阅读投影派生索引，ChapterSummaryMaintenance/Repo 依据同一章原文及 source_hash，Web 阅读只消费最终章纯文本，ExportService/ExportDocument 使用实际阅读内容。S3a 时正式局部修改仍先从字符串导入再导出落库，append 直接拼字符串；S3b 已退役该正式文本写回链。迁移前唯一 dev 库有53份 TEXT 正文版本（38 ACCEPTED、1 EDITED_ACCEPTED、14 SUPERSEDED），均已按下述契约无损转换，不将状态/数量当文学判断。

- 权威值唯一：沿现 ProseDocument，Draft.document 唯一保存有序 blocks 的 JSON 对象（schema_version=prose-document/v1；blocks=[{kind:text|line_break,text:原字节}]）。连续同类块规范化为最大连续区间，text 不含 CR/LF，line_break 仅原有 CR/LF 序列；空文档为空 blocks。真实新稿不得为空白；历史空白稿仍保留并正确表示不存在正文。不是段落实体，不赋稳定跨版本 block_id；实际消费者只有同一 draft/base_hash 内的 tN/bN 定位，独立身份目前无真实消费者。仅未来确有跨版本引用或独立编辑语义时审定。
- Domain 负责文档构造、结构值编码/解码、拼接和编辑；Persistence 的唯一 Ecto 类型只把结构值映射到 JSON，读取不再拆纯文本，修改不再将结果降成字符串。新正文、追加和整章/作者直接提供的原文是输入文本，在实际写入/编辑边界转为文档；局部操作直接消费持久文档并返回文档。ProseCandidate 的 body/items 是不可变的真实提案输入/选择计划及来源证据，不是正式 Draft；保留原件、合法单正文与现 typed 区间方案的资格，候选读改从原件构造同一文档值，输出新独立提案。禁止在历史记录中补造文档或篡改原请求、决策、来源哈希，亦不为旧 sN 恢复执行路径。
- 当前章投影由真实 Scene 顺序 + 当前 Draft.document 得到。只为实际文本消费派生原样 content（阅读、字数、FTS、摘要、证据和哈希）；编辑定位使用实际文档块，不解析阅读/Markdown/JSON 文本。内部投影可带文档及由其机械派生的显示值，不是两套存储；真实 UI wire 只供应实际阅读字段，不把 domain struct 直接序列化。SQLite 位置快照用 JSON 对象内 text 块的实际非空白存在性查询，不加载正文，不把 JSON 非空当正文存在，不增可漂移 presence 字段。现章 source_hash、base_hash、搜索来源版本/索引指纹保持同原文字节、真实身份/版本和原有效元数据的语义；存储编码切换不构成文学变化，不能因此作废摘要、材料依据或候选。阅读/导出共同使用真实章纯文本，导出不得用 trim_trailing 删去最后一章末尾空格或换行。
- 单向迁移：沿现 Ecto migration 入口，在真实迁移事务内将 drafts.content 重命名为 document 并逐批转换既有全部稿件（含旧版本）；验证每行新编码解码后原文字节相同，行身份、场归属、状态、revision、时间不改，任何失败整批回滚。无新表、第二正文列、双写、运行时旧格式 fallback、重建库或历史候选回填。原索引、摘要及证据不因纯编码变化重建或改写。2026-12-12 作者明确授权现唯一常驻 dev 库本次迁移，回滚预验和正式 Ecto 迁移已完成，全部稿件与其它表保全。该授权不扩大到其它数据库或新增/复制数据库。实际最新稿件查询先在 SQL 排名真实 Draft 身份，再连接原 schema 读取真实文档类型；避免 Ecto map 子查询丢失自定义类型，不另加字符串解码 fallback。真实读写链回滚验证及剩余原生/实模义务见 [P1 S3b](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#领域对象与模型请求结构保真治理2026-12-11doing)。
- 验收：独立核混合 CRLF/CR/LF、组合 Unicode、空白、Markdown 字面量、末尾空格及空行、重复同文和多场边界；文档编码往返严格原字节，真实原有身份/版本及摘要来源、搜索资格不变；新建/追加/局部改字/明确改结构/作者编辑后采纳仍仅合法目标变更；正式文档无文本重解析；空白/标点 SQL presence 与领域判断一致。核真实原生阅读、搜索、候选来源、采纳和导出；真实模型与文学效果另证。B90 纯排版计划、B101 直接编辑、S4 历史/request 边界及 S5 综合验收保留，不为此提前建富文本全集或编辑器。

#### S3c / B90 只调整分隔的确定性文档行为（2026-12-12 实施设计）

排版不是文学重写。复用现 `ProseDocument` 的实际文字/换行块与范围应用行为。首版仅在已有 CR/LF 序列或句末标点及其闭引号之后的真实字节边界调整 0/1/2 个换行；按原场文档字节坐标区分重复句，当前章 `base_hash` 绑定短 fN 引用，不新增持久块身份。已有分隔位置优先，未选边界、合成场间分隔、全部非 CR/LF 字节和场归属恒定。若所选行数与现行数相同保留实际 CRLF/CR/LF 编码；减少保留已有前缀，增加沿已有末个换行编码或默认 LF。仅改变实际选择，拒绝未知、重复、非法行数和全部无变化。原有文字替换与结构范围操作不承担只排版的专有不变量。

`ProseRevision` 只组织真实章/场和版本限定的分隔引用、供应覆盖、多个稿件原子计划；由同一 `ProseDocument` 执行分隔变换，独立核非换行字节。预览与采纳复用同一实际计划，保存重新核基线与预览字节，不执行未授权的模型正文。详见 VS-00M §6.2 B90 现行契约与 VS-04 章级分段计划，B90 任务记录真实证据。不恢复旧 Writer/ProseFormatting、第二候选或段落表；B101 直接作者编辑另按实际明确目标及现权威事务核定。

**组件验收**：调用方在稳定接口表达实际操作；真实对象和原文由唯一责任方维护，消费者不解析渲染结果；增加一种实际支持的内容结构不应迫使全部 Provider 了解其领域类型；仅显示变化不影响权威材料版本/采纳资格，真实内容/结构变化应有对应证据。保留作者意图及裁决，不以模块数、行数、Token 降低单独评价收益。具体材料、请求与实施边界见 [VS-00C](../contracts/VS-00C-creative-context-assembly-contract-pack.md)、[VS-00L](../contracts/VS-00L-authoring-run-transcript-request-ir-contract-pack.md) 与 [P1](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md)。

---

## 3. 对象分组总览

小说层对象分为 4 组：

1. 主结构对象
2. 资产对象
3. 连续性对象
4. 风格对象

### 3.1 主结构对象

用于表达这本书的主创作骨架。

包括：

- `work`
- `worldbuilding`
- `main_outline`
- `volume`
- `arc`
- `chapter`
- `scene`
- `draft`

### 3.2 资产对象

用于表达跨层复用的世界和叙事资产。

包括：

- `character`
- `faction`
- `location`
- `relationship`
- `item`
- `ability`
- `organization`

### 3.3 连续性对象

用于表达时序演化和长期一致性。

包括：

- `state_snapshot`
- `timeline_event`
- `foreshadowing`
- `worldrule`
- `chapter_summary`

### 3.4 风格对象

用于表达作者意志和写作偏好。

包括：

- `style_sample`
- `writing_preferences`
- `brief`
- `feedback_patch`

---

## 4. 对象身份规则

所有小说层对象都必须具备稳定身份。

### 4.1 最小身份字段

至少包括：

- `id`
- `object_type`
- `work_ref`
- `status`
- `created_at`
- `updated_at`

### 4.2 `work_ref`

小说层对象默认归属于某个 `work`。

即便对象位于更细层级，也应可向上追溯到作品根对象。

### 4.3 `object_type`

必须显式存在，不能只靠表名或代码类型推断。

### 4.4 ID 规则

建议遵循 Foundation id 规范：

```text
<type>_<stable_unique_id>
```

例如：

- `work_xxx`
- `chapter_xxx`
- `foreshadow_xxx`

---

**身份与位置的前向澄清（2026-12-04，设计评审）**：沿 [08 §7.2](../08-novel-element-model.md#72-创作坐标体系)，对象身份及真实作品归属与章/卷/场排序、标题、当前创作位置分离。具体章节身份沿 B25 已有稳定 chapter_ref、结构排序与维护沿 VS-00J/B30/B93；合法重排/重编号不产生新章身份，关联引用按稳定身份核对，依赖顺序的派生值基于当前结构重新计算，真实历史引用与证据不倒写。不得将章节标题、章序、最远进度、用户当前浏览对象充当稳定 ID 或写授权；连续正式目录的目标及旧数据处置仍由 B93 的既有契约和作者裁决负责。此处不改变既有 ID 编码规范或新增通用位置实体。

**2026-12-09 最新作者方向：位置与内容对象独立。** [VS-00J《作品结构位置与创作资产》](../contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md) 为实际结构契约。新增的领域语义是经明确建立的有序 slot（稳定 slot_id，可空挂接），不是给所有自然语言位置建实体；卷/章/场继续用现各自稳定 ID，work 归属不随顺序变化。位置号由当前有序关系派生，不是 slot 或内容对象身份。slot_ref 与 object_ref 必须区别；旧章号、标题、历史挂接不能重绑。两对象之间可插入的间隙只是操作值。空位置没有内容对象，未挂接的实际对象不等于未采纳候选。持久承载和具体交互字段由 B93 CP0 审定，不在本对象模型另造一套关系或版本中心。

## 5. work 作为根对象

`work` 是小说层的根对象。

### 5.1 work 的职责

至少包括：

- 作品身份
- 当前活动上下文
- 作品级元信息
- domain root scope

### 5.2 work 不应承担的职责

不应把所有细节都塞进 `work`。

例如不应把：

- 所有人物完整档案
- 所有章节正文
- 所有连续性状态

都直接内嵌在 work 中。

### 5.3 作品级作用域

下列对象默认向 work 归属：

- all main structure objects
- all asset objects
- all continuity objects
- all style objects

---

## 6. 主结构链

主结构链决定了创作主路径。

### 6.1 推荐主链

```text
work
  -> worldbuilding
  -> main_outline
  -> volume
  -> arc
  -> chapter
  -> scene
  -> draft
```

> ADR-0004 已冻结 `volume -> arc -> chapter -> scene` 为 canonical relation。这里的主链按缩进限制写成线性示意；实际父子关系为 work -> volume -> arc -> chapter -> scene -> draft（章级草稿可直属 chapter）。

**主结构链的最新解释（2026-12-09，作者确认方向）**：Work 的有序卷位置挂接 Volume；Volume 自己的有序章位置挂接 Chapter；Chapter 自己的有序场位置挂接 Scene；Draft 仍按 Scene 身份保存。父级内容对象携带自己的子结构，移动挂接不重建/串换后代对象。任一实际位置可以为空；未挂接的真实内容对象及其子结构仍归 work，但不在从 Work 根可达的当前阅读树中。空父位置无实际子对象容器（未来若需在空父位置下独立预留子树，先核作者需求，不建立平行层级）。arc 保持 ADR-0028 的卷内设计语义，不新增 arc 层或通用树对象。上文旧线性主链、ADR-0004 引用只作历史示意；当前关系、生命周期与存储切换以 VS-00J 最新节为准。

### 6.2 `worldbuilding`

表示作品级世界观主体，不等于所有设定碎片。

它更像：

- 世界观总览
- 设定组织容器

### 6.3 `main_outline`

表示整书级主线骨架，不等于卷级或章级细纲。

### 6.4 `volume` 与 `arc`

二者用于中观结构。

建议：

- `volume` 更偏出版 / 连载卷级组织
- `arc` 更偏剧情弧 / 副本弧

二者不要求每个项目都同时强依赖，但模型上都应留位置。

ADR-0028 / `contracts/VS-00J` 冻结二者关系：`volume` 是 canonical middle-structure parent，`arc` 是 volume-local story-planning unit；单个 `arc` 不跨 `volume`（arc 层仍无对象，NEM-GAP-02 余项）。注：旧引用「ADR-0004」为失效引用（ADR-0004 实为 OrchestratorDecision v3），已按 B11A CP0 修正。

### 6.5 `chapter`

表示章级创作单元与章级结构节点。

### 6.6 `scene`

表示场景级创作单元。

场景是默认细粒度写作和长跑 checkpoint 的自然候选边界。

### 6.7 `draft`

表示正文稿件对象。

draft 是 Scene 所属正文稿件的唯一权威对象，不等于最终阅读投影；S3b 的 `Draft.document` 按 §2.5 保存结构化文档值及原文字节。其单向存储切换及已证/待验边界见 §2.5 S3b；作者候选原件仍保留为提案与来源证据。

---

## 7. 资产对象

资产对象是跨层复用的叙事资产。

### 7.1 资产对象的特征

它们通常：

- 不从属于单章
- 可跨卷、跨章反复引用
- 既是结构引用对象，也是连续性依赖对象

### 7.2 `character`

人物对象是资产层核心对象。

它应承载：

- 相对稳定的人物档案
- 当前状态引用入口

但不直接承担全部时序演化；时序变化应更多通过连续性对象表达。

### 7.3 `faction` / `organization`

用于表达势力、组织、阵营。

### 7.4 `location`

用于表达地点和空间锚点。

### 7.5 `relationship`

用于表达人物或资产之间的重要关系。

### 7.6 `item` / `ability`

用于表达物件、能力、体系等高复用设定资产。

---

## 8. 连续性对象

连续性对象用于表达“这本书现在是什么状态”。

### 8.1 连续性对象的共同特征

它们通常：

- 带时间或阶段含义
- 带 anchor
- 带 revision 敏感性
- 多为维护产物或维护驱动对象

### 8.2 `state_snapshot`

表达某个锚点下的重要状态切面。

### 8.3 `timeline_event`

表达时间线上发生了什么。

### 8.4 `foreshadowing`

表达伏笔的埋下、延续、回收状态。

### 8.5 `worldrule`

表达必须受约束的硬规则。

### 8.6 `chapter_summary`

表达章级压缩摘要，属于连续性与 memory 的关键桥梁对象。

---

## 9. 风格对象

风格对象表达作者意志，而不是作品事实。

### 9.1 `style_sample`

保存风格样本或参考文本来源。

### 9.2 `writing_preferences`

保存长期稳定的风格偏好、禁忌、节奏偏好、口癖偏好。

### 9.3 `brief`

保存局部阶段的临时意图。

例如：

- 某卷 brief
- 某章 brief
- 某次长跑 brief

### 9.4 `feedback_patch`

保存在线反馈产生的增量修正。

它作用于当前阶段或局部范围，不等于长期 `writing_preferences`。

### 9.5 风格对象与连续性对象分离

风格对象决定“怎么写”，  
连续性对象决定“写的是不是同一本书”。

---

## 10. 对象归属关系

对象之间必须有明确归属。

### 10.1 work 级归属

默认直接归属于 work 的对象：

- worldbuilding
- main_outline
- all asset objects
- all style objects

### 10.2 volume / arc 级归属

> ADR-0028 历史口径中 chapter.volume_id 为必填。2026-12-09 最新位置模型中，实际阅读归属由 Chapter 所挂接的 slot 的真实 Volume owner 决定；脱挂章仍归 work，不伪造父卷。卷蓝图仍归 Volume，arc 仍是卷内规划单位而非新增结构层。切换后原 volume_id 不再是独立可写权威；详见 VS-00J 最新节。

归属于中观结构的对象：

- volume
- arc
- chapter

### 10.3 chapter 级归属

默认直接归属于 chapter 的对象：

- scene
- chapter-scoped briefs
- chapter summaries
- chapter drafts

场的实际阅读归属同理由 scene slot 的真实 Chapter owner 派生；场自身和稿件的原身份与所有权保持。跨章移动场不意味着重写 draft.scene_id；原章/目标章的当前正文、摘要和位置依赖需真实重核。原直接 chapter_id 关系为旧实现，按 VS-00J/B93 一次性收敛后退役其独立写入权威。

### 10.4 scene 级归属

默认直接归属于 scene 的对象：

- scene drafts
- scene-specific maintenance outputs（如有）

### 10.5 连续性对象的归属

连续性对象不一定有单一父对象，但必须至少有：

- `work_ref`
- `anchor_type`
- `anchor_ref`

---

## 11. 引用规则

### 11.1 默认规则：跨对象用 id 引用

对象之间默认只持有对方 id 或 ref，而不是深层内嵌快照。

### 11.2 可以使用的 ref 类型

至少支持：

- `work_ref`
- `parent_ref`
- `owner_ref`
- `anchor_ref`
- `related_refs`

### 11.3 内嵌的限制

允许少量：

- summary
- denormalized preview
- cached labels

但这些必须被视为派生信息，而不是权威源。

### 11.4 不允许的默认做法

不建议：

- 在 chapter 里内嵌完整角色对象
- 在 character 里内嵌所有场景历史
- 在 worldbuilding 里内嵌所有规则和地点全文

---

## 12. anchor 规则

anchor 是小说层的重要建模手段。

### 12.1 anchor 的作用

回答：

**“这个对象是相对于哪一个结构节点成立的？”**

### 12.2 anchor 最小字段

至少包括：

- `anchor_type`
- `anchor_ref`

### 12.3 典型 anchor

至少支持：

- work
- volume
- arc
- chapter
- scene

### 12.4 哪些对象必须支持 anchor

至少包括：

- state_snapshot
- timeline_event
- foreshadowing
- chapter_summary
- brief

### 12.5 哪些对象通常不需要 anchor

通常不需要：

- work
- character 的主档案层
- writing_preferences

---

## 13. 生命周期状态边界

对象必须有基本状态，但 Domain 不应把所有状态复杂化。

### 13.1 推荐通用对象状态

至少支持抽象状态：

- `DRAFT`
- `ACTIVE`
- `ARCHIVED`
- `SUPERSEDED`

### 13.2 主结构对象

主结构对象一般经历：

- 创建
- 活跃编辑
- 被替换或归档

### 13.3 连续性对象

连续性对象更常见：

- active
- resolved
- invalidated
- archived

### 13.4 风格对象

风格对象更常见：

- active
- superseded
- archived

---

## 14. revision 敏感对象

不是所有对象都必须同等 revision 敏感。

### 14.1 高 revision 敏感对象

至少包括：

- draft
- chapter
- scene
- state_snapshot
- foreshadowing
- worldrule
- brief

### 14.2 中等 revision 敏感对象

至少包括：

- main_outline
- volume
- character
- relationship

### 14.3 低 revision 敏感对象

至少包括：

- style_sample 原始样本记录
- archived summaries

说明：

低敏感不代表无 revision，只是冲突处理频率较低。

---

## 15. adoption 敏感对象

不是所有对象都要走 adoption。

### 15.1 默认应 adoption 的对象

至少包括：

- draft
- chapter_summary
- state_snapshot updates
- foreshadowing entries
- reading projection refresh artifacts

### 15.2 可直接成为权威记录的对象

视 policy 而定，但某些低风险维护产物可在特定条件下自动进入权威层。

### 15.3 adoption 规则必须对象化感知

对象模型至少要让系统知道某个对象：

- 是否需要 adoption
- 是否来自 tentative artifact

---

## 16. 阅读投影边界

对象模型必须服务阅读模式，但不能把阅读投影当成创作源对象。

阅读投影在对象模型中表现为对象族，而不是单个对象：

- `reading_projection_root`
- `reading_projection_toc`
- `reading_projection_chapter`
- `reader_recap`

### 16.1 可进入阅读投影的核心源

至少包括：

- accepted drafts
- accepted chapter ordering
- accepted volume ordering

### 16.2 不应直接进入阅读投影的对象

至少包括：

- tentative drafts
- raw checkpoint summaries
- style preferences
- unresolved foreshadow maintenance records

### 16.3 阅读投影是派生层

阅读投影应被视为：

- accepted 源对象的投影

而不是新的创作源权威。

---

## 17. memory 与 summary 关系

对象模型必须允许 summary 成为一等派生对象。

### 17.1 哪些对象常需要 summary

至少包括：

- work
- main_outline
- volume
- chapter
- draft
- long-run checkpoints

### 17.2 summary 的位置

summary 不是把全文覆盖掉，而是：

- 作为独立对象
- 或作为独立 summary record

### 17.3 不应混淆

`chapter_summary` 是连续性对象，  
不是对 `chapter` 主对象的字段偷懒塞一个摘要就完了。

---

## 18. 对象与 maintenance 的关系

很多对象并不是用户手工创建的，而是维护流程产出。

### 18.1 典型 maintenance 产物

至少包括：

- chapter_summary
- state_snapshot
- timeline_event
- foreshadowing scan result

### 18.2 maintenance 产物的特点

它们：

- 通常由 hook 自动草拟
- 默认先进入 pending / tentative 路径
- 之后通过 adoption 进入权威层

### 18.3 因此对象模型必须支持来源追踪

至少要能回答：

- 这个对象是谁产生的
- 是用户直接创建，还是 hook 草拟
- 基于哪个源对象和哪个 turn / task

---

## 19. 对象与 long-run 的关系

long-run 本质上就是围绕这些对象推进。

### 19.1 long-run 主要读哪些对象

至少包括：

- work
- outline / volume / chapter / scene
- active assets
- active continuity objects
- active style objects

### 19.2 long-run 主要写哪些对象

至少包括：

- draft artifacts
- maintenance artifacts
- checkpoint summaries

### 19.3 对象模型必须适配长跑

例如：

- scene 作为自然 unit
- brief 可绑定到 chapter / scene / task
- continuity 对象可在 checkpoint 后维护

---

## 20. 与 Foundation 的接口

对象模型必须通过 Foundation 机制接入。

### 20.1 依赖的 Foundation 机制

至少包括：

- identity rules
- authority / budget
- memory tiering
- consistency / revision
- adoption
- audit

### 20.2 对象模型不能改写的 Foundation 规则

包括：

- authoritative state 与 tentative 的边界
- revision / base revision 原则
- adoption / mutation 的可追溯性
- task / turn 的基础状态机

---

## 21. 与 UI 的接口

对象模型不直接决定 UI 布局，但决定 UI 能看见哪些结构面。

### 21.1 结构面板主要消费的对象

至少包括：

- worldbuilding
- main_outline
- volume / arc（ADR-0004：默认树为 volume -> arc -> chapter -> scene）
- chapter
- scene
- character
- foreshadowing
- timeline_event
- worldrule
- style objects

### 21.2 阅读模式主要消费的对象

至少包括：

- accepted drafts
- accepted chapter / volume ordering

### 21.3 主工作台主要消费的对象

主要通过：

- result cards
- adoption cards
- progress cards

间接消费对象，而不是总是直接浏览对象表。

---

## 22. 对象模型与数据库实现的边界

本文定义的是领域对象模型，不是最终表结构。

### 22.1 允许的实现差异

未来实现中可以：

- 一个对象一张表
- 多对象共享一类表
- 某些对象先用文档化 JSON 存储

### 22.2 不允许破坏的语义

无论如何实现，都不能破坏：

- 对象分组
- work 根归属
- anchor 语义
- adoption 边界
- revision 归属
- 阅读投影边界

---

## 23. 后续文档依赖

后续文档将基于本文展开：

- `22-continuity-model.md`
- `23-style-and-author-intent.md`
- `24-novel-intent-catalog.md`
- `25-maintenance-hooks.md`
- `26-context-assembly-policy.md`
- `27-reading-projection.md`
- `28-authoring-lifecycle.md`

如果后续文档和本文冲突，应回到本文修订，而不是各写各的。

---

## 24. 本文冻结的硬骨

本文正式冻结以下对象模型硬骨：

1. 小说层对象分为 4 组：主结构 / 资产 / 连续性 / 风格
2. `work` 是小说层根对象
3. 主结构链默认是 `work -> worldbuilding -> main_outline -> volume -> arc -> chapter -> scene -> draft`（ADR-0004；章级草稿可直属 chapter）
4. 对象默认通过 ref 建立关系，而不是深层内嵌
5. 连续性对象和风格对象与主结构对象分离
6. anchor 是连续性与局部风格对象的重要机制
7. 阅读投影只消费被采纳的权威创作源，不直接消费 tentative
8. 对象模型服务领域语义，不等于最终数据库表结构

---

## 25. 本文暂不冻结的内容

以下只定边界，不定最终实现：

1. 每个对象的最终字段全集
2. volume / arc 的完整字段 schema（**卷级蓝图最小槽已由 VS-00J 冻结**，完整字段/arc 仍未冻结）
3. relationship / item / ability 的最终精度
4. summary 对象是单独表还是统一 summary 机制

---

## 26. 下一步

对象模型之后，最自然的是：

1. `22-continuity-model.md`

因为现在主结构、资产、风格、连续性对象的分组已经定了，下一步就该把连续性对象的细节和它们之间的关系真正展开。

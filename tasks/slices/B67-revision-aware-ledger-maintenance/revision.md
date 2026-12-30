# B67 · 回改旧章与有效来源

[总任务](../B67-revision-aware-ledger-maintenance.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　doing（现役机制已复核；实窗与 G4/B54 联验待补）

**本步结果**　沿 G3、G4 对照改前改后，保留独立证据和未决冲突。按需查影响，16 沿原件追查，不整批重做。 见第四组。


<a id="knowledge-revision-delivery"></a>

## 改旧章或改规则后仍成立的依据（2026-12-27）

**四层落实与验收**　原章删去一次告知，后章还有独立证据。作者只问“哪些地方要重看”。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创区分已证矛盾、可能受影响和未覆盖处，先解释再等修改委托。 | 有引用但仍成立的段落不误判，无引用的因果影响也能指出。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [16](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary) 沿 [25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) 看原稿依据，结合 [06](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-prose)、[07](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter) 查后文，按需做[来源追查](trace.md)。 | 能从稿查来路，也能说明反查已覆盖哪些版本，不能把未登记当作无影响。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 按原章改前改后提供真实差异、依赖出处与独立证据。 | 试改不污染正式依据，生效后下轮不再使用失效结论。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 只停用依赖已失效来源的派生结果，保留原件与独立决定。 | 迟到整理不覆盖新版本，不自动重写全书。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照保留第二处来源与删去唯一来源。看两次请求、影响说明及换会话续文，复查作者只咨询时正文未变。

**todo，承接人物与世界资料的修订影响。** 先沿现有材料版本和实际引用核对正文、作者决定、正式规则、旧整理各自的来源，分别检查改前与改后的请求。与 [G3、G4](../VS-00G-fact-inventory-run.md#knowledge-delivery) 共用一条作者改口，分辨旧依赖失效、独立证据仍有效和需要作者处理的真实冲突。没有可证引用关系时只报已查范围，不按同名批量作废。

实窗删去一次告知，另一处独立告知和作者早已确定的规则保留。再替换一条规则，原条目退出当前资料，旧章文字不自动改写，单纯移动章节不改变故事里的生效日。跨会话续写核对新依据和未决差异。旧验证与剩余冲突裁决分别保留。

**第四组 16 已按[方案 C 定稿](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#source-tool-boundary)。** 沿 [AU11-4](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review) 与[来源双向核查](../../../docs/design/notes/2026-12-27-story-analysis-and-coordination.md#source-directions)，先查指定稿的已有历史材料，再按一条已改决定或规则的旧版，找真实关联过该版的稿。核对同版底稿沿用、修订稿已删相关文字、另章仍有独立依据三种结果。只能证到稿就不声称定位到句，不能从未查到引用推断后文无影响。先证明已有读口的实际缺口与检索代价，再决定是否需要独立反查，未批准新工具或依赖图。 [百章取材复核与反例](trace.md#source-trace-100)已补充，当前不新增独立入口。

<a id="impact-executor-audit"></a>

### 正式改稿后的按需追查（2026-12-27，原 Hook 候选 02）

**2026-12-27 作者确认。** [02 正式改稿影响追查](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#impact-review)移出独立 Hook 候选。正式修改后按需追查的业务要求由本任务承接。原业务立即停用失据材料，已有派生资料由各自的维护能力重核。主创按需查找直接引用、重读可能受影响的后文并核实独立依据，是否修改后文仍由作者决定。保留第四组 16 的条件性反查需求和 [B105 首期范围](../B105-authoring-hooks.md#hook-start)。

#### 实际发生过哪些变化

基线 `41cecb6b`，只读核对开发库《天龙八部神游记》截至[第 80 章正式回执](../VS00D-G-GAP-RECONCILIATION.md#L4676)的记录，截止北京时间 2026-12-27 21:21:20。按本书正式动作的来源交互、会话、回合、工具结果和交付引用定位原件。再核正式章位、写入目标、回执所指的稿件和实际正文。80 章各有一条新建正文回执、一份对应的已采用正文，逐章按稿件中的原有文字块和换行顺序还原，与对应交付正文相符。

- **已交稿后修改与正式回改分开。** 这 80 条正文写入均为 `create`，没有正式旧章换版。第 77 章多次改待审稿的记录不计入。8 条全书规则的正式写入、3 次正式人物修订及 2 次直接编辑概况均早于第一章入书。不能拿这批书稿估算正式回改后的真实漏查率。
- **取舍确有调整。** 截止该回执有 2 次调整、12 次撤销。用决定引用与被替换的具体版本匹配变更前已交稿件的 `material_basis`，12 次变动能找到明确引用，合计去重后 7 份正文交付，落在第 4、39、41、52 章。这 7 份均未成为正式采用稿。按同一条件查变更前已经采用的正文，命中 0 份。结果仅限已记录的引用，不能排除未声明的文学联系，也不能把旧稿数报成需要修订的正式章数。
- **历史正式回改的正例。** [12 月 23 日真实桌面记录](../VS00D-G-GAP-RECONCILIATION.md#p1-cp5-b67-c2f)已核第一章撤去告知、第二章独立告知仍在。主创经正常重读能改判首知并续写。这里只沿用原任务的限域结果，不推断系统能自动查全长篇后文。

#### 反查记录能把范围缩到哪里

从 80 份已采用原件的取材记录选出 `chapter` 和 `search_excerpt`，分别为 259 和 83 条。342 条按同书来源会话、观察引用、对象及材料版本均能找到对应工具观察。按来源章和取用章去重，得到 275 对关系。只把它们作为查找线索。实际修订会[沿用底稿材料](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L224)，部分观察只覆盖一页或检索片段。记录不足以证明本次重读、写入时依赖了哪一句，或主创在后文实际采用了什么含义。

| 从已采用的一章出发 | 直接有记录的后文 | 逐层沿后文的取材记录继续，按章去重 | 能说明什么 |
|---|---|---|---|
| 第 64 章，左肩受伤 | 65、66、67、68、74，共 5 章 | 65–80，共 16 章 | 第 74 章明确仍是左肩。第 67、68 章有伤势和复看，未直接写“左肩”。第 76、78、80 章写到左肩姿态或恢复，均无对 64 的直接取材记录 |
| 第 17 章，买秤 | 18、19、24、74、75、76、77、78、80，共 9 章 | 54 章 | 第 77、78 章明确提到半袋谷种，第 19 章只记录来自 17 的检索片段。仅凭依赖链无法证明这 54 章都写到了这笔交易 |

以上按现存引用做只读对照，没有修改第 64 或 17 章。把“左肩”改为“右肩”是为了判断反查方法能否找准范围的假设。更早的第 31 章也写过左肩受伤。即使命中文字，也要分辨人物、伤次和独立依据。上述数量均不代表实际冲突数。没有据此建立全书依赖图。

#### 原有职责与重新考虑的条件

1. **当前有效性。** [正文写入](../../../apps/novel_persistence/lib/novel_persistence/prose_repository.ex#L65)核版本和实际依赖。[取舍变更](../../../apps/novel_persistence/lib/novel_persistence/work_decision_repo.ex#L171)可核给定稿的依据，[作品变化队列](../../../apps/novel_persistence/lib/novel_persistence/work_review_queue.ex#L17)处理已有派生结果的失效。此类保护不等后台分析。它们各自的范围都不能充当全书后果清单。
2. **查直接关系。** [原件查材料](../../../apps/novel_application/lib/novel_application/adoption_service.ex#L26)从已知稿出发。给定旧版反查哪些稿引用过它，按[第四组 16 讨论](../../../docs/design/notes/2026-12-27-story-analysis-and-coordination.md#source-directions)先评估原有入口。此处只读核数不代表产品已有相同查询。
3. **判断实际影响。** 主创按委托结合原章、正文检索、人物处境和独立证据，区分已证冲突、值得重读的线索与未覆盖的范围。作者若只问影响，不改后文。另有修订授权时沿[原修订与交付](../AU11-creative-partner-conversational-voice/local-revision.md#revision-delivery)办理。

**复验仍待完成。** 沿[原回改场景](#knowledge-revision-delivery)，先核正式换版后旧依据退出、独立出处保留及迟到结果不能覆盖新版本。再从作者询问“后面哪些地方要重看”开始，核对明确引用但仍然成立、未直接引用却确有影响的两类反例，查跨会话续写的实际请求、成稿与作者取舍。第 64 章换肩仅作分析对照，本次未改书或新增实窗验收。

### 2026-12-30 23:20 现役机制复核

基线 `ae1ef0cc`。按 16 方案 C，不增反查工具、Hook、全书图或保存副本。

- 正式正文采用前由 `ProseRepository.verify_context/2` 核实际章位与 `CreativeMaterialRepo.verify/2` 的逐项当前版本；试稿不进入正式原件。规则、取舍、章与搜索片段分别按实际 owner 核版。历史用料仍保留在稿件中，不能当成本轮取材。
- `MaterialSource.changes/3` 按实际观察分组重核版本，旧观察标 stale/unavailable，所有旧页失效时给原有回读路径；`CharacterPassage.adjudicate/2` 核原段、唯一重定位和必要上下文，原段或语境变化只使受影响归属退出，另一段证据继续有效。
- 取舍修订沿 `CreativeMaterialBasis.revision/4`、`WorkDecisionRepo.withdrawn_dependencies/2` 只移除明确撤销或本次同项重新选择的旧依据，其余依据仍须在原事务核版。不能把未知当撤销。CP3 已沿 `WorkReviewQueue.reset_chapter/4` 及 `AuthoringSessionLog.observed_chapters` 保护迟到旧读和旧领取。
- 复跑既有直接产品验证：CharacterPassage 4 项、AdoptionRepository 15 项、作者撤销取舍后保留独立依据及旧章迟到读回两项（共 21 项通过）；另单跑取舍源版本失效一项通过。既有开发库 Sandbox 回滚，无新增库。12-23 实窗独立第二告知仍在的历史证据继续有效，但不代签本版操作。

本轮没有发现需在 B67 新建通用能力的已证缺口，不改产品代码。还需同一实窗批次用真实作者回改（试稿与正式换版、另一章独立出处、仅咨询后文影响不改书、换会话供给）复核；规则替换随 G4、时间解释随 B54，保留各自验收义务。无直接引用但语义影响、旧稿过时引用的真实修复路径如在实际操作中阻塞再登记和处理。

# B101 · 正式资料的直接操作与委托维护

[总任务](../B101-author-direct-work-asset-editing.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　按修订、撤下、恢复核直接操作与委托拟稿，保留已验概览，目录和各类资料的其余义务保留。


<a id="formal-knowledge-maintenance"></a>

## 6. 已生效的资料怎样改口（2026-12-28 七组工具复核）

**四层落实与验收**　同一正式条目对照“我直接改”和“帮我拟一版”，再核撤下与恢复。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 作者决定正式内容，主创仅在受托范围拟稿。 | 能区分当次写法、长期决定、未采用稿与正式资料。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 沿现有对象维护和分类修订入口核可达性，不预设通用改删工具。 | 各类分别列可直接办、可交修订稿及尚无入口的操作，未开放时不宣称办成。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#template) | 给当前有效版、适用时期、作者手改与可追溯原件。 | 撤下后不作现行依据，历史仍可查。恢复按实际生效版更新。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 直接保存与委托交稿分权。核新旧版本、作者确认和相依资料。 | 只交稿不改正式值，冲突保护作者修改，旧后台结果不能复活撤下项。 |

**设计与实窗分验**　CP0 先按原分类核已有能力。已获准的操作在真实桌面逐类比原件、预览、回执、重开与后文，概览已验不能代签其余对象。

**归 CP0 的设计核对，尚未核定新增操作。** 现有[设定边界](../B101-author-direct-work-asset-editing.md#L41)与 [CP2、CP5](proofreading.md#L17-L27)已有直接维护任务。[G4–G6](../VS-00G-fact-inventory-run.md#knowledge-delivery)仍分别负责资料原件、提案、模型实际查用和再次创作。本项先核作者能否亲自处理、何时需要委托主创及已有能力究竟能覆盖哪一步，不默认建设四套改删工具。已验证的概览范围不代签其他对象。

1. **先找真实对象。** 分开看本次写法、仍有效的作者取舍、未采用稿、正式资料、源章节和 AI 整理。前两种分别沿当前委托和 20、21。查对应的正式读口与来源版本，比较作者直接给出确切修正和“帮我重拟一版，先给我看”。后者必须保留作者取舍。不能只给出直接编辑按钮就当主创可以替作者提交。
2. **核现有路径。** 先沿 [正式世界规则目标](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L181-L195)、[当前范围](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L254-L266)、[类别及替换](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6-L18)查原对象是否有合法动作。分别记录作者主动改、主创受托交修订稿、正式确认、历史及后继取用。能执行的复用原入口，缺动作时明确所缺对象、授权及后果，先回对应设计审定。
3. **按原对象复核。** 下表各案分开判断。保留有意留白和原件，不把“未能操作”推成“作者不再需要”。禁止新增相反条目冒充对现有条目的纠正。没有确认的删除、批量改动或后台代决不实施。

| 来源及场景 | 区分的结果 | 由谁验证 |
|---|---|---|
| 北岸候船处搬迁、禁令写错、后来改制、当夜一次通融 | 单地背景、原条纠错、故事内分期和例外。查 11B 设计及当前世界规则替换范围，不能只靠新版本号推断何时生效 | [G4](../VS-00G-fact-inventory-run/G4.md#worldbuilding-scope)、B64 |
| “这一章允许多写内心”“原来那条全书限制以后取消” | 前者不改正式规则。后者先分清是 21 的约定，还是已正式采用的 11C、11D 稿。核改或停止适用的对象和相关独立依据 | [G5](../VS-00G-fact-inventory-run/G5.md#writing-rule-tool-review) |
| “当时是买秤，正式记录误写成借秤” | 先查原章。只改 AI 概括归 14C，改原章归 18，独立正式事实的纠正或撤下另核。12A 仅新增 | [G6 事实](../VS-00G-fact-inventory-run/G6-facts.md#plot-fact-scope)、B67 |
| “读者已经知道伞的来历，但旧悬念条目写错了”“不再追这条线” | 分开纠正原记录、停止追踪、作者改向与正文已兑现。12B 只新增，27B 只处理未采用交付 | [G6 伏笔](../VS-00G-fact-inventory-run/G6-suspense.md#foreshadowing-scope)、VS-00F |

**结果判据。** 随获准的原业务纵切在真实桌面核改前、预览、作者真实提交、冲突与回读，原条及其他独立依据可查。旧章所知、当前可用内容、重开和下一场要与实际结果一致。不能操作时如实说明限制，不把作者自行编辑、讨论过或新增另一份稿计为完成受托修订。按同一对象的真实缺口再确定方案和执行条件。

<a id="formal-maintenance-cases"></a>

### 6.1 从一条改口到下一场的验证安排（2026-12-28）

**作者按方案 C 整体确认[正式作品资料持续维护机制](../../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#formal-material-maintenance)。** 沿[逐类维护对照](../../../docs/design/notes/2026-12-28-formal-material-maintenance.md#operations)核实本节场景。[具体工具取舍](../../../docs/design/notes/2026-12-28-formal-material-maintenance.md#tools)另审。已确认维护原则和边界，直接操作的具体字段、新增模型入口和权限仍须核定。保留 CP0、原队列顺序及真实验收义务，未实施本次新机制。

**已核事实。** `e24314b7` 的[作品设定结构](../../../apps/novel_persistence/lib/novel_persistence/schemas/memory_item.ex#L12-L29)和[生效值](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L4-L8)已与 §2.2 的早期字段清单不同。原清单所列 `valid_from`、`valid_until` 不能当作现行能力。[当前查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L253-L273)按书、全书范围和已确认状态过滤，目标替换只取世界规则。[处理路径](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881-L1925)保留替代关系。不能从被替代推断主动停用或故事内废令。此处为源码核对，未读真实库或签收新场景。

| 对照与原任务 | 首项核实 | 作者可观察的判据 |
|---|---|---|
| 先以[买秤](../../../docs/design/domain/22-continuity-model.md#L892-L914)核正式原条修订，与 [G6](../VS-00G-fact-inventory-run/G6-shared.md#plot-tool-review)、[AU11](../AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs) 共用 | 区分只答错、AI 概括错、正式事实条目错、作者要求重写原章。正式条目误作“借”是待验对照。分别核对作者亲改、委托修订、保留旧稿不采用与处置后重开 | 只改原条，不能新增相反条目。买秤原文、故意说成借的对白和其他独立出处保留。下一场按真实来路写，作者无须重说 |
| [G5](../VS-00G-fact-inventory-run/G5.md#writing-rule-tool-review) 的取消倒叙限制与 [G6](../VS-00G-fact-inventory-run/G6-suspense.md#foreshadowing-scope) 的停止追踪 | 比较局部特许、撤回作者决定、撤下独立正式条目、停止提醒和已回应。查实际授权与原对象。核后续新版本出现后要求恢复部分旧文 | 不自动启用更早版本，保住新例外，使用历史内容不恢复旧授权。主创可提出建议，不替作者回收伏笔或改正文 |
| [G4](../VS-00G-fact-inventory-run/G4.md#worldbuilding-scope)、[B54](../B54-continuity-time-and-state/timeline.md#time-material-delivery)、[B64](../B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)、[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) | “二更改三更”分别核追溯改错、登基改制、救命船例外、误撤重启。对照同一时点的正叙、倒叙及不同人物知情范围 | 保留旧法期间与独立证据。原稿、实际条文、当前判断和作者取舍各有出处。只改一条不清空全书，重开与旧任务迟到不复活失效依据 |

**接续及验证。** 资料生命周期是否需要新的独立操作由本项和对应领域先查真实缺口，再交作者逐项核定。已有概况、人物、目录、正文按 §4 的原职责推进。工具迁移仍由 AU11 与对应原任务承接。获准后沿真实 Tauri 从所见原件到作者决定、实际回执、重开和同书新会话写作，按 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire) 和 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 分清提供、实际取用和写对。另核同名异书、旧版冲突、未发编辑、重复提交和结果未知。资料主动恢复与派生重核的责任分开，不将撤下、失效或恢复做成无差别的通用开关。

<a id="revision-tool-comparison"></a>

### 6.2 写作风格、创作约束、关键剧情事实及伏笔的正式修订（2026-12-28）

**作者确认本题方案 C，三项能力划分与职责边界定稿。** 依[正式作品资料持续维护机制](../../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#formal-material-maintenance)与[三项分工](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#formal-entry-revision-scope)，[G5](../VS-00G-fact-inventory-run/G5-revision.md#writing-requirement-revision-delivery) 合办风格与约束的单条修订，[G6](../VS-00G-fact-inventory-run/G6-shared.md#plot-material-revisions) 分别负责关键事实、伏笔与悬念。比较依据见[四类修订](../../../docs/design/notes/2026-12-28-formal-material-maintenance.md#revision-tool-scope)。本项继续核直接维护、版本和处置。写作要求的指令已整体定稿，[关键剧情事实修订](../VS-00G-fact-inventory-run/G6-fact-revision.md#plot-fact-revision-delivery)指令已整体定稿，[伏笔与悬念修订](../VS-00G-fact-inventory-run/G6-suspense-revision.md#foreshadowing-revision-delivery)指令已整体定稿。未启动实施或实窗验收，不改 G1 顺序。

1. **先核原条和真实消费者。** 在 `e24314b7` 复核[正式原件、旧稿资格、采用和工作台展示](../../../docs/design/notes/2026-12-28-formal-material-maintenance.md#revision-tool-scope)。目前五类可新增，替换的目标获取、原稿变化检查、正式事务及界面说明仍限定世界规则。对照 11B 可复用的版本保护，不能仅放开分类。按本任务 CP0 核作者自己明确修改与委托主创拟稿的不同路径。
2. **与 [G5](../VS-00G-fact-inventory-run/G5.md#writing-rule-tool-review) 验写作要求。** 用同一悬念分别调整叙述方法与情节解决手段。只改表达时另一项仍有效。另核一次局部反馈、已有作者决定改口及取消限制均不误交正式修订稿。缺原条不切换到新增。
3. **与 [G6](../VS-00G-fact-inventory-run/G6-shared.md#plot-tool-review) 验事实和疑问。** 同一素材有两条可用记录时，先纠正证言，再只改线索设想。分别核原章、前史、说话人、作者所定留白与正式采用范围。将“借秤”改准不改原章。改伞柄线索不增加角色所知，不把猜想、未写的情节或谜底写成已发生。原有买秤例和[§6.1](#formal-maintenance-cases)的撤下、恢复、分期对照另保留。
4. **整体后果。** 依 [AU11](../AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs) 和 [B92](../B92-creative-capability-effectiveness-audit/tool-evidence.md#seven-tool-comparison) 共用实际工作台旅程。相同委托、同一批有效原件和证据范围下核可见入口、第一次选稿与结果、额外澄清、误用及作者返工。覆盖同名、跨会话与异书、完整原条和分片、未采用手改、两稿竞争、正式替换失败与回执未知。用 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)、[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) 核新旧版本、独立出处和后继成稿。没有旧目录的有效对照时明示缺证，未获准不部署多套同效入口。

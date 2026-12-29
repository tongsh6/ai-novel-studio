# B54 · 故事时间的取得、推算及入口迁移

[总任务](../B54-continuity-time-and-state.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　核跨会话接续、时间推算和查证路径。保留 CP1a 未通过项，替代能力验证后再退原 15 入口。


<a id="time-tool-consumption-review"></a>

## 8. 15 号工具为何不能稳定支撑续写（2026-12-27，问题已核，产品定位已定）

**作者指出现行机制有根本性缺陷。** [原目标](../../../docs/design/notes/2026-10-26-story-timeline-management.md#L6-L18)是让后续写作接得上已过去的时间。保留 §6 方案 C 的领域职责和 CP1a 已验证的局部运算。当前 `analyze_story_time/v2` 要求主创临时重建事件和关系，不能凭这个入口已经存在，认定长篇时间承接已实现。已定的产品定位见[§8.3](#story-time-delivery)，当时的方案对照见[第四组审阅稿](../../../docs/design/notes/2026-12-27-story-analysis-and-coordination.md#time-redesign)。本次未授权修改生产工具、建立持久化结构、增加执行器或调整排期。

### 8.1 同一次调用的实发参数和回流

基线 `00410b05`，只读核对本机 `log/llm-calls/dev/2026-12-DD.jsonl`，分别取 24、25、26、27 日前 54、911、533、863 行。共 2,361 条物理请求记录，2,334 条 HTTP 200，其中 2,228 条提供该工具。按响应顶层实际工具调用计次，用调用标识在同一运行的后继请求逐次核对工具回执，避免重复统计历史消息。两次作者委托共调用 5 次，集中在 25 日。提供次数含普通写作等无须核时的轮次，不用作成功率分母。日志按已有保留策略管理。

| 25 日调用行 → 回流行 | 实际委托与输入 | 回流和独立核对 |
|---|---|---|
| 41 → 42、43 → 44 | [第四章追问](../VS00D-G-GAP-RECONCILIATION.md#L3725)，要算遇袭至今多久，辨明郎中下山和失踪时间。先列 11 个事件、9 条关系，再列 10 个事件、8 条关系 | 两次都将未入书的第四章交付回执当作读稿来源，该回执没有可选正文段。中间尝试按正式章读取，未取得该稿原文。两次均未算成。原文支持到哪里、时间由谁说出、以哪一天为参照，仍须独立判断 |
| 693 → 694、695 → 696 | [第 21 章修订](../VS00D-G-GAP-RECONCILIATION.md#L3998)，要保留夜间油纸、次早与秤同失。已回读同一交付稿两页。第一页完整段为 t1–t196，第二页为 t197–t309 | 两次均选第一页的观察编号，分别配上第二页的 t253、t254 和 t252。文字已经在实际请求中，页和段未配对。前四次外层均报 `unavailable`，内容为 `story_time_source_required`。合法来源核对应保留，跨页配对不宜继续由模型手抄 |
| 709 → 710 | 同一修订委托，后来读到另一版稿。2 个事件、1 条关系。输入已明示夜间换纽 `before` 次晨发现丢失，查询正是这两个端点 | 工具成功。返回 `before`、严格大于零日、无已知上界、`partial`，无约束冲突。没有推得额外日期，也没有判定纸的归属。第一个事件说明含“旧绳裹着油纸留在秤盘上”，该事件只引 t254，所引段落本身写的是换纽。其他段落仍需分别核实。核准段落身份不代表解释已经被证实 |

**证据边界。** 四次失败暴露了两种可达输入错误。唯一成功的查询复述了输入给出的先后关系，不能证明整稿连续性已解决。不能由这五次推断所有调用无效，或认定任何新的触发方式必然改善创作。另见 §7.9 的两组反例，已有材料时出现错算，作者指出写条日后也能不调用工具而改对。保留原 CP1a 实窗未通过的范围。

### 8.2 首轮场景与验收边界

1. **先核一处可用的时间依据。** 复用原案的便条、渡口与第 4 章正式正文和未采用稿并存的例子。沿作者委托和正确版本，分清写条日、读条日、约定日、是否赴约。测试前写清可核实的相对日期和仍然未知的部分。正文以外的设计可以约束待写场景，不直接变成已发生事实。
2. **再核跨章承接。** 用同一事件链的明确时长、模糊时长、倒叙和并行做对照。当前目标能重新取得经核的时间关系与出处。模型只需指出要解决的时间问题、必要的语义解释及歧义，无须重建整张关系表。现有计算只在输入单位和关系适合时复用。跨日与经过时长分开核算。改一处再回写旧章，验证独立来源保留、迟到结果失效。联动 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)、[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) 和 09E。
3. **用续写结果核对替代能力。** 真实 Tauri 里从自然委托走到提交稿、作者回改、正式写入、新会话续写。逐次核对相应请求中的时间参照、可查依据、实际文本和作者是否仍须自己指出日期。先与原件直读、已有资料取用作比较。按[已定迁移条件](#time-tool-migration)核复杂比较是否仍有独立价值。设计讨论期间保留生产现状，不以增加指令、强制调用、放松版本核验或只看工具成功回执结案。

<a id="story-time-delivery"></a>

### 8.3 让当前时间跟着创作继续（2026-12-27）

**作者确认[故事时间持续管理的产品定位，方案 C](../../../docs/design/domain/22-continuity-model.md#story-time-management)。** 本项承接原需求、§6 领域职责与 §8.1 已查问题。主创解释事件语义和时间参照，应用维护必要依据、确定性计算、版本有效性和当前创作取用。原任务仍在进行，局部工具的机制验证不代签跨章使用。时间线的[全书创作定位与资料复核](#timeline-authoring-review)见下一节。未批准新增存储、独立入口、定时扫描或 Hook 执行器。

**从创作作用核必要性。** 作者强调实例有局限，先沿[时间线在小说中的作用](../../../docs/design/notes/2026-12-27-story-time-materials.md#time-purpose)判断资料是否有用。先看即使日期完全正确，主创能否接住人物过去的选择和后果、主动安排并行故事怎样相交、判断转折还缺什么铺垫，再看改变发生次序与改变讲述次序对读者体验分别有什么影响。也要容纳无明确年月、刻意省略和有意打乱顺序的写法。以下场景提供实际反例，不能据此要求逐场填表、明写日期或固定调用工具。

1. **先核原件与参照。** 从 §7.9 的“昨日写、后日见”开始。写条日、读条日、约定日和是否赴约分别取证。接着改变写条日或地点，核日期和行程分别受到什么影响。保留原委托和便条原话，作者不必为系统先算出答案。按 §8.1 核未入书稿、跨页配对和旧观察的真实资格。
2. **再核持续承接。** 用[第 80–81 章](../VS00D-G-GAP-RECONCILIATION.md#L4674-L4682)的归家、看草籽、赴谷和照料关系核两条线共同事件。沿[第 82 章](../VS00D-G-GAP-RECONCILIATION.md#L4686-L4689)验证上章已写入、终答失败后，新会话沿真实版本继续。另验明确与模糊时长、倒叙、跨日未满一天、冲突和独立依据，保留原船期及交接未通过的内容。
3. **核写作请求和成稿。** 由真实 Tauri 工作台发起续写、换线、回写和局部修订，按 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire) 与 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 对照每次相关请求实际收到的时间前提、来源、后继文字和重复纠偏。区分主动取得、主创补查、作者代答、读到仍用错和成稿正确。改口和移章分别沿 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)、[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)复核。现有关系核算和目标时点取用仍不足时，再沿 [AU11-4](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review)核独立 15 的必要性。

<a id="timeline-authoring-review"></a>

### 8.4 全书发展与叙事创作怎样共用时间依据（2026-12-27）

**作者确认[时间线贯穿全书、支撑故事发展与叙事创作](../../../docs/design/00-vision-and-engineering-roadmap.md#timeline-authoring-purpose)。** [连续性模型 §30.1](../../../docs/design/domain/22-continuity-model.md#timeline-foundation)承接这一定位。前稿 28 项仅为讨论输入，已由[时间线资料模型定稿](../../../docs/design/domain/22-continuity-model.md#timeline-implementation-scope)替换。[取得、修订与模型取用](#time-material-delivery)具体方案待审，实施未启动。原 §7–8 的已知失败与验证义务保留。

**先从本书已有的创作选择验证时间是否真正有用。** 复用 §8.3 的真实续写和回改过程，先核同一件事经过了哪些变化、谁据此做过选择、读者在哪一幕才可能看见。作者已有原稿和决定能回答时直接沿用，保留无明确日期的场景。按原职责分别交付以下结果。

| 对照 | 首个操作、依赖和完成判据 |
|---|---|
| 世界时间改变 | 将同一事件实际提前或延后。B54 核仍能成立的先后和期限、不同线何时有共同参照。不能推定无关人物已同步得知。沿 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)重核确有依赖的部分并保留其他独立来源 |
| 人物获知时机改变 | 事情本身不动，只改一个人何时读到或得知。沿 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-scope)核改前改后所知、当时处境与成稿选择，仍要允许人物不相信或有意隐瞒 |
| 叙事安排改变 | 事情和人物获知都不动，只改哪种信息先讲、重述时跟谁看。沿 [VS-00F](../VS-00F-five-ledgers-three-state/perspective.md#timeline-reading-review)核前后文和实际阅读效果，不能把回忆重述重复计时 |
| 规划改变 | 用原大纲或同一委托试一个不同的转折。对照计划和已写的前提，给出可继续发展的可能与代价。作者选择以前保护正式稿。沿 [AU11-4](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review)和 [G1](../VS-00G-fact-inventory-run.md#knowledge-delivery)核目标及真实取用，不能用计划代签已经发生 |

这些对照用于核定创作结果，不能由此直接要求新增数据表、工具或执行器。原有角色和工具权限、首期 Hook、实际请求与真实桌面验收范围不变。

<a id="time-material-delivery"></a>

### 8.5 时间资料怎样到达下一次创作（2026-12-27）

**作者确认[时间线 50 项落地范围](../../../docs/design/domain/22-continuity-model.md#timeline-implementation-scope)与[维护原则](../../../docs/design/domain/22-continuity-model.md#timeline-maintenance-principles)整体定稿。** 8 项必要结构、11 项条件结构、5 项自然语言、15 项关联原资料、11 项主创判断。原 §7–8 的未通过范围保留。具体的[逐项取得与修订](../../../docs/design/notes/2026-12-27-story-time-materials.md#time-items)、[Hook 分工](../../../docs/design/notes/2026-12-27-story-time-materials.md#time-hook-review)、[模型取用](../../../docs/design/notes/2026-12-27-story-time-materials.md#time-model-use)仍属待审设计。[15 入口取舍](#time-tool-migration)另已确认。当前生产调用保持原状，未新增执行器或存储。

**新增实发核对，2026-12-27。** 基线 `7e6845d2`，只读本机 `log/llm-calls/dev/2026-12-27.jsonl` 第 902–914 行，按同一运行和调用标识核对响应及后继回执。相关章节结果见[第 83 章《半页》](../VS00D-G-GAP-RECONCILIATION.md#L4692-L4696)。未重新调用模型或改书。

- 第 905 行是首稿请求。已有第 81 章《谷西》t1 后半夜到家、t45 崔伯谈窑烟、t73 韩判断张应当在院子等她的原文，以及第 82 章《窑烟》的正文。t73 是韩的判断。该次可选材料中有第 81 章和第 82 章全章，正文稿声明的 11 个取材短引用里，章材料只选第 82 章尾段 [3800,4066) 和第 3 章，未选第 81 章。该稿写成初次告知至今六日并让张出现在谷西。第 906 行显示该稿已交付。
- 作者纠偏后第 908 行修订被拒，不能计作新交付。第 909 行修订选择了第 81 章，仍有昨夜才归家等偏差。第 912 行再修订，随后交付并由作者确认。三份成稿、修订来源和正式入书以原任务为准。13 次请求均提供 `analyze_story_time`，未见调用。它们独立于 §8.1 的取样范围。
- 区分“请求中已有”“可选作依据”“交稿声明使用”“成稿实际一致”。有字样不能证明用对，未选也不证明模型没看见。首次与修订都不能据此断定根因只在工具、资料缺失或模型理解。后续既核应用是否提供可辨的参照和来源，也看不由作者先给答案时能否写对。

**承接步骤，具体方案待审。** 以下与 §8.3、§8.4 同场验证，保留百章观察后原有排期。

1. 先核一个正式场景的接续。用 §7.9 便条和第 81–83 章检查原文身份、参照选择及何时可知。应用认清已读来源和版本，主创不重新拼页段。保留纯构思、无明确年份、未采用试稿、作者明确要求换线的对照。
2. 在真实 Tauri 里用同一位主创续写、回写、调序、只改一项再换会话。分别核人物实际所知与读者所见，[B64](../B64-coordinate-aware-memory-consumption.md#knowledge-scope)负责适用窗口，[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)核失效与独立依据。沿 [VS-00F](../VS-00F-five-ledgers-three-state/perspective.md#timeline-reading-review)核规划变化后能否给出不同而成立的写法。查看授权、真实写入、后继请求、成稿与作者返工，不能用旧版迟到结果、空档或后台已读替代。
3. 对照原文直接使用、按目标取得相关依据、确有额外价值的跨线比较。保留现有有效的多步计算、上下界、无公共参照、冲突和历史回查。单独核日序与实际时长。无须明确调用也应能写对。若移除前台计算会让主创失去合法的复杂比较能力，先解决缺口，不能直接退役。沿 [AU11-4](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review)核迁移结果，沿 [B105](../B105-authoring-hooks.md#hook-start)保留首期边界。

<a id="time-tool-migration"></a>

### 8.6 15 号工具的迁移和时间资料的形成（2026-12-28）

**四层落实与验收**　跨章写便条、读便条和约定赴约，夹入一次倒叙。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创判断故事时点与叙述顺序，确认日期不推断真的赴约。 | 跨会话仍能说明起算点，模糊时长、并行事件不虚构精确间隔。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 沿 [15](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-tool-boundary) 的既定分工复用已核关系、应用推算和原文查证。 | 不强制重建整张时间表，缺依据给具体查法，保留已有可用计算。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 区分写条日、读条日、约定日及当场处境。带入证据、时长与缺口。 | 切换叙述位置或回改事件后，后继请求能重新取得适用的依据。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 只在参照、单位和版本成立时推算，撤错后重核相关结果。 | 无共同参照保留未知，试稿未采用不改正式时序。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对比日期明确、含糊和倒叙三种续稿，按原文独立推算后核实发和正文。保留 CP1a 未通过项，替代能力验明后才退旧入口。

**已定方案 C，尚未实施。** 按[VS-00M §19](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-tool-boundary)，日常管理、可靠推算和有关前提的供给归应用。现行复杂接口不再是未来必备项。独立比较与假设推演保留为有条件的候选。§8.1–8.5 的反例、依赖与未通过结果保留。[§8.7](capture.md#time-relation-capture)记录移出独立执行器 03 的决定和重要时间关系的取得方案。

**本次核实。** 基线 `44ec7719`。已有[第 78 章实发补证](../VS00D-G-GAP-RECONCILIATION.md#L4718-L4722)显示，买秤的正确时间依据和作者纠正实际进入请求，首稿仍写错。结合 §8.5 不能把再送同一批原文的收益当作已知事实。

对照[第 87 章记录](../VS00D-G-GAP-RECONCILIATION.md#L4724-L4729)，只读本机 `log/llm-calls/dev/2026-12-28.jsonl` 中相应四个主创运行的 17 次请求，按调用标识对应后继回执。第 10、13 行请求里作者已经说明纸由岳勋带走、未经阿婆同意不公开。第 11 行未能按正式章读尚未采用的稿，第 12 行回读指定交付原件，第 13 行提交修订。第 14→15 行的取舍结果仍是 `unresolved`，第 15→16 行才是 `committed` 且有效，第 17 行再办理作者明确的定稿决定。能读原话、决定已保存、正文已采用、后续创作遵守四件事分别核实。该样本未验证跨次自动取用，也未执行新 Hook。

**后续以实际结果核迁移。**

1. 先在 §8.3 的便条和 §8.5 的跨章接续中核原件、指定位置、前提归属和修订后重开。补一个不点名日期的自然续写，验证主创未主动提问时也能取得当前有效约束。无法确定时有查证路径，不让主创重建全书关系或重抄页段配对。
2. 对照原件直接取用、按目标恢复已知前提、必要的应用内推算，核先后、日序、时长、条件、上下界、无连接和局部冲突。加入一处跨线改期的假设，确认不改变原书。保留独立原文、历史回查、合法材料资格及作者改口。实窗取证沿 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 分清实际输入、选用、成稿与作者返工。
3. [AU11-4](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review) 同步核入口、历史与反馈。替代能力未验证前保留现行运行入口。若已核实的复杂问题仍需手工重建且反复出错，再单独评审比较工具。保留 [B56 CP3](../B56-quality-maintenance-gates.md#automation-delivery) 全书时间线与回改核算的独立义务，不因迁移前台入口销账。

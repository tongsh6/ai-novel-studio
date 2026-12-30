# B54 · 整理一条可复用的时间关系

[总任务](../B54-continuity-time-and-state.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　按时间资料分工，用原件整理一条先后、日序或时长。自然语言能说明就不强求数字。


<a id="time-relation-capture"></a>

### 8.7 主创在正常创作中如何留下时间关系（2026-12-28）

**作者已确认移出 [03 故事时间与人物处境核对](../../../docs/design/notes/2026-12-27-hook-executor-candidates.md#story-time-review)。** 时间依据、人物处境、内部推算及版本保护仍由本任务和原领域承接。全书时间线仍沿 [B56 CP3](../B56-quality-maintenance-gates.md#automation-delivery)推进。保留第 74 章伤势、第 78 章时间归属、§8.5 第 83 章和 §8.6 第 87 章反例。首期 B105 不新增相应执行器。

**2026-12-28 作者确认方案 C。** [原件优先，主创按需明确留下一条时间关系](../../../docs/design/domain/22-continuity-model.md#time-relation-decision)，具体取舍见[§8.8](#time-relation-entry)。独立前台工具已另行确认。最小输入原则已另行定稿，结构化关系范围已定，跨次留存形状仍待审。不要求重新填报 15 的事件关系表。原有 13、12A、04、交稿与作者决定各自的边界保留。以下步骤只作实施方案，未启动研发。

1. **先看现有路径够不够。** 在真实 Tauri 对话中，从作者实际要写的场景取用原文、人物资料、作者决定和大纲。对比第 87 章明确取舍能直接用和第 78 章跨段、易混的时间参照。记录没有额外整理时能否写对、主创是否自行辨认及作者是否反复重述。只有原件不足以免去实际返工时才验证附加动作。
2. **核第一次取得与下一次使用。** 主创只给出一条有用的关系和可辨依据，应用认准当次真实来源、版本及范围。已有正式原件先行。分别核未表达、暂时解释、明确整理、实际提交、换会话重新取用和成稿。沿 [AU11-4](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review)、[B71](../B71-provider-message-fidelity/wire.md#instruction-wire)与 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)检查输入、后继请求及作品结果，不以普通答复、取材列表、旧分析回执或保存在库里代签。
3. **核修订的边界。** 假设、尚未采用或已舍弃的稿不进入正式作品的当前依据，手改只看最终实际版本。分别试改无关措辞、改参照、删唯一依据、保留第二处独立来源及移章。沿 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)与 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-scope)验证旧结论及时退出、独立来源保留、读者可见位置重核、作者否定不被恢复和跨书隔离。结果未知先核实，不重复登记。
4. **不缩小原目标。** 未整理、材料歧义或缺失时仍能按当前原文继续创作并诚实说明范围。主创未先察觉的已知前提仍须由应用按目标提供。出现持续漏取时先查发生在哪一步，不能由本次决定直接派发后台扫描、要求作者逐章确认或用删除旧工具作为完成证据。

<a id="time-relation-entry"></a>

### 8.8 时间关系整理的前台入口与复用（2026-12-28，作者确认独立入口，方案 C）

**作者确认[主创按需明确留下一条有据解释](../../../docs/design/domain/22-continuity-model.md#time-relation-decision)及[独立前台工具](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-tool)。** 先复用已有原件和资料。只有独立保留确有价值的联系才需要新增动作。[按四项原则和项目元原则复核的入口比较](../../../docs/design/notes/2026-12-27-story-time-materials.md#time-relation-entry)比较原入口、随稿可选字段和独立前台整理。[§8.9](#time-relation-input-review)已定输入原则，名称、参数、存储及上线路径未定。保留 §7、§8.1–8.7 的反例和未验义务。

**原始请求只读复核。** 基线 `fe621f11`。复用 §8.1 同一批本机 12 月 25 日物理请求，逐一核对实际发出的正文观察、完整文字段及模型提交的引用。统计只描述请求里存在的文字，不代表其中所有版本仍具有本次整理资格。未重建数据库或重跑模型。

| 该日日志行 | 当时可见的材料 | 要验证的设计差异 |
|---|---|---|
| 41、43 | 第 41 行模型组织了 11 个事件、9 条关系，事件和关系合计 21 处依据选择、36 次引用段落。指定第四章的交付回执没有可用原文段，其他读到的材料有相同段号 | 拒绝没有读到的正文依据。只给能回读实际原件的路径，不能按段号去其他章补齐 |
| 693、695 | 同一稿两页合计 309 个带引用的文字段。模型为 t253、t254 或 t252 配错页 | 已经明确的页段对应关系由应用持有，主创按原段旁的单个短引用选择。不能用重复整页输入或串页放松资格来解决 |
| 709 | 正文读取涉及 6 个交付原件，5 个不同原件都有 t306，存在两种不同文字。这一次实际配对正确，计算成功 | 仅改成裸段号仍会撞号。保留原件身份、版本及必要语境。一次工具成功也不能证明以后能跨次恢复正确的解释 |

**建议按创作结果逐步验证。**

1. 先看[《雾渡》两章船期和不同夜晚的簿子](readback.md#L33-L50)等正式原件能否直接解决独立审读后的接续。对照[已有的写前整理试验](comparison.md#L41-L59)，不重复增加准备步骤。另保留第 87 章可直接用作者原话、只讨论、无须整理和不记住的场景。上面的第 21 章未采用稿只作定位误用对照，不能据此开放正式资料写入。
2. 输入和执行约定定稿后，沿 Application、领域、持久化和真实桌面对话验证可用材料、明确选择、提交及回执、回读与纠正。第一步只核已有正式原件，完整范围保留同书新会话、已承诺的试稿隔离、直接改稿、移章、作者否定及原文独立依据。时间记录不得触发或取消人物选段的补查。
3. 同批验证探索与实际使用。按 [AU11-4](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review) 核宣告与错误反馈，沿 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire) 和 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 核真实供给、主创行动、有效依据、后继请求、交稿和实际写法。让作者从真实 Tauri 对话检查原件、指定修订和重开结果。对比是否少重述一次、是否减少找错页与重复登记，保留新旧错误、漏记、误报、额外等待和被迫返工。原路径同样有效时不以工具调用数签收增益。
4. 最终实现必须同时满足取消、重放、恢复、历史回查、跨作品隔离和旧依据失效，沿既有直接产品验证与外部真实桌面操作验收，不另建验证框架。未调用整理工具不应妨碍已知前提的主动取用。仅设计审阅，不变更百章观察及原排期。

<a id="time-relation-input-review"></a>

### 8.9 时间关系的最小输入及下次创作（2026-12-28，作者确认最小输入原则方案 C）

**已定项。** [第三组独立前台工具](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-tool)只整理一条关系。按[全书导航目标](../../../docs/design/00-vision-and-engineering-roadmap.md#whole-book-navigation)，一次成功要能帮助后续在恰当时机找回前提、认识选择，保留作者改向的余地。[一份依据、一条关系](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-input)已定。自然语言与结构化表达择一。应用负责身份、核版、确定性计算与持续维护。[§8.10](#structured-time-relations)关系范围已定，名称、具体字段与存储未定。

**短引用的实证限制。** 在 `d7ec9d7d` 对照[第 88 章](../VS00D-G-GAP-RECONCILIATION.md#L4746-L4752)，只读本机 `log/llm-calls/dev/2026-12-28.jsonl` 第 19–33 行的原请求。15 次均声明现行 `analyze_story_time`，没有新工具。第 19 行 `pcall_my62av42_bk` 的 `prepare_chapter_work` 只有 5 项取材可选，模型提交 11 个不同编号，其中 8 个在所供历史调用里出现，却不在当次可选范围。按调用号核后继回执为参数错误。第 20 行改选 3 个有效编号，第 21 行收到章工作设计。第 21 行交稿请求也确含第 87 章那句保密决定，首稿仍有泄露。旧号可见不代表当前可用，收到正确原话也不保证采用正确。这是现行取材与成稿的反例，不能据此认定模型为何误选，或推断新工具已经有效。

**依 §8.8 推进的设计和验证步骤。**

1. 先核同一原段的两件事、跨页同段号、同名原件与当前合法来源如何对应。区分一段证据、一个确切事件和一条有条件的解释。首读时没有预存事件也能表达一次联系。用 §8.8 的错页和本节的过时引用核反馈，不放宽来源资格，不要求重输事件表。
2. 沿 [AU11](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review) 和 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)核当次声明、传输与真实接收的字段一致，保留自然语言、确切日序和整段时长的区别。已有原件足够、只能确认相对关系、需要跨关系计算、无法对齐或相互冲突分别实测。§7.9 的原场设计只作规划依据，不能冒充已读正式正文。
3. 随 §8.7–8.8 同批验证读取、纠正、重开与换会话。沿 [G1](../VS-00G-fact-inventory-run.md#knowledge-delivery) 与 [全书审读](../VS-00F-five-ledgers-three-state/navigation.md#whole-book-navigation)观察主创是否得到当前窗口和有效方向，人物是否凭当时所知行事，作者有意改向后是否仍被旧解释误导。单独核原文直接使用也能成功的对照。时间工具不替主创选下一条线。
4. 沿 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)分开记录可用、实际提交、回执、再次供给、实际取用、成稿与作者返工。看漏选、重复录入、错用旧号、参照倒置、把计划当事实和额外调用是否减少。当前仅有原系统证据，未启动实现、产品测试或新实窗验收。

<a id="structured-time-relations"></a>

### 8.10 从创作场景核定结构化时间关系（2026-12-28，作者确认 3 类 13 种关系）

**已定与待审。** 沿[最小输入原则方案 C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-input)，一次只提交一条有据解释。[时点、日序、经过时长 3 类 13 种关系](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-scope)已定稿。[§8.11](#time-relation-instructions)承接已定稿的指令、动态选项与反馈。先核一条联系能让下次续写少错在哪里。未授权实现、增加后台任务、切换 15 或变更百章观察。

**同一句“第五日晌午”在两次托付中的效力不同。** 以 `d7ec9d7d` 为核对基线，复用本机 `log/llm-calls/dev/` 下对应日期的原始请求，按响应调用编号对后继回执。消息位置自 0 起。只核当时确实出现的内容，没有重新创作或读写作品库。

| 真实场景 | 同一请求、交稿及后继回执 | 对方案的约束 |
|---|---|---|
| [第 32 章《水程》](../VS00D-G-GAP-RECONCILIATION.md#L4235-L4246) | 12 月 26 日第 206 行 `pcall_my48sl36_w` 的第 4 号消息有作者说的第五日晌午回第八户接孩子。交稿把到谷与这个时点混用。第 207 行回执指向首稿 `art_my48tpui_1e`。后来真实改稿保留第三日傍黑到末渡、第四日清早分开，由两个人分头行动 | 约定对象和地点必须随时间取回。数字正确也可能接错事情。时间依据应帮助主创发现“回去接孩子与继续赴谷如何兼顾”，分头行动只是实际采用的一种写法 |
| [第 84 章《沟口》](../VS00D-G-GAP-RECONCILIATION.md#L4698-L4700) | 12 月 27 日第 921 行 `pcall_my5yv8hr_xk` 的第 9 号消息里，档案取舍的旧问句提到“第五日晌午”，答复保留她先说第五日的悬念。第 15 号消息为第 79 章原文，t59–64 是另一次托孙婆，明说“说不上准数”“早则七八日，迟则半个月”。该次修订稿又写出第五日晌午交人。第 922 行回执为 `art_my5ywyfc_xw`。作者再纠正，第 924→925 行交出 `art_my5z30i0_1sb` | 同一孩子、相似托付和作品级取舍不能证明同一次约定。旧问句不能当作者新要求。人物估计不能直接变成 7 至 15 整日的硬界限。两处材料同在不证明偏差由哪一处引起 |

**按原任务推进，以下是验证方案。**

1. **第一步核最难分的同一场。** 先沿已有读章、取舍与交付路径，看无需整理时应用和主创能否区分两次托付。再在确需跨次使用的场景核同一出处、同次事件、参照与对象如何取回。核作者原话、提问、决定的实际效果、人物证言和正式版本。验证未建立联系时仍能写，有明确期限和当前目标时无需等作者再次提醒。
2. **对照可计算与不可计算。** 从 §7.9 核写条、读条、拟见面，分别改日期、时段和地点。用[第 21 章](timeline.md#time-tool-consumption-review)验证前后不等于过满一天，用 §8.3 个人经历和并行线核同日、同一时点、重复叙述及换线。以 [§7.6 原领域义务](../../../docs/design/domain/22-continuity-model.md#L246-L258)核反向、严格边界、单侧与双侧、3 整日接 2 整周、周长未定、无共同参照、局部矛盾和历史回查。第 32 章分线不作为标准答案。
3. **跨层验证。** 实施获准后由 Application 按当次原件给出最小合法输入，Domain 核相容前提和推算，沿已核资格保存、读回与纠正。[AU11](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review)与 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire) 核三种协议的真实声明、调用和回执。沿 [B64](../B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)、[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)核回写、调序、改口、跨会话和版本失效。改计划不挪动正式历史，改讲述顺序不自动改日序。单工具成功不能代签时间线管理。
4. **作者能看到什么。** 由真实桌面自然接续、换线和重开。沿 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)核哪些前提主动给到、主创主动查了什么、哪些进入后续请求、哪些在下一场起了作用。与 [VS-00F](../VS-00F-five-ledgers-three-state/navigation.md#whole-book-navigation) 对照作者保留偏离和改向，核建议是否有依据、成稿是否兼顾全书、是否减少作者重述。分别保留模型认错对象、应用错供、引用失败、约束无法计算和作者主动选择。实窗及新机制效果均未验证。

<a id="time-relation-instructions"></a>

### 8.11 时间关系整理指令、动态选项与回执（2026-12-28 作者确认整体定稿，未实施）

**四层落实与验收**　主创读到一条后文要用的时间关系，分别试模糊先后与明确时长。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 有复用价值才整理，保留原有不确定性。 | 普通接写可直接完成，“几天后”不能被擅定为三天。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [整理](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-instructions) 一次只留一条，按可选项用文字或定稿的三类十三种结构。 | 核原件引用、单位和边界，缺参照可只留文字，结果区分已保存与可计算。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 给已读事件、原段版本及确有依据的参照，补读后更新选项。 | 同名事件能分辨，未采用稿不会出现在正式时序依据里。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 应用核引用、上下界与计算条件，重放沿原结果。 | 过期原段不能入账，无共同参照不硬算，回执未明不重复记。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　从原章整理到同书换会话重新取用，核原句、实际关系、应用计算与后文措辞。跨次留存形状沿原任务待审范围处理。

**已定范围。** [结构化能力范围](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-scope)确认为时点 5 种、日序 4 种、经过时长 4 种。仍是一份依据配一条关系，文字和结构择一。作者确认 `record_time_relation` 的名称、四段指令、参数、动态选项、22 条反馈与 5 条局部提示整体定稿。见[工具级指令全文](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#time-relation-instructions)及[两种声明与实际使用示意](../../../docs/design/notes/2026-12-27-story-time-materials.md#time-declaration-example)。当前 `d7ec9d7d` 仅核生产源码与已有观察，未切换现行 15。以下为原 §8.7–8.10 的下一步，不改变排期。纠正职责见[§8.12](corrections.md#time-relation-correction)定稿。

1. **先从一处正式读章做到下一次接续。** 沿 Application 的真实请求核原段资格、当前作品和会话、委托、原件、版本、完整文字及范围。主创能直接指出两端，应用按实际提交留下一条可查、可纠正的解释。核无预存时点也能用。以 §8.8 的同号不同稿、跨页配错，§8.9 的旧调用号和 §8.10 的两次托付为反例。无权、未读或只讨论不产生写入。
2. **声明与反馈同源。** 与 [AU11](../AU11-creative-partner-conversational-voice/story-review.md#story-analysis-review)、[B71](../B71-provider-message-fidelity/wire.md#instruction-wire)复核实际发送和接收的分支、来源选项、三个协议投影及同一调用后继回执。区分文字、三类关系、只有文字、无可选时点、无周长、无合法材料。检验误用取材号、引用失效、混填、界限倒置时能否只纠正出错处，不误导重写或错误重提。实测主创看到的错误路径，不能仅凭声明形状认定反馈清楚。
3. **保存、计算、纠正和继续写作一同验。** 沿 §8.10 及 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption)核实际结果、推算依据、原件回查、明确纠正、同书换会话、作者改口、未采用稿隔离和无须调用的直接接续。对照回执未明、重放、取消、换版、冲突及无共同参照。不能发明回执或把历史解释当新授权。让真实桌面上的作者能看到并纠正实际影响，沿原件继续。若需补齐限定稿内、规划内或独立纠正能力，留在同一闭环。按 [VS-00F](../VS-00F-five-ledgers-three-state/navigation.md#whole-book-navigation)核主创能否据时间和全书方向主动给出选择，保留作者有意改向的空间。不以模型必须调用作为通过条件。

**本轮仅核设计示例。** 基线 `d7ec9d7d`。用现有 Ajv 离线核[两份示例声明](../../../docs/design/notes/2026-12-27-story-time-materials.md#time-declaration-example)的 JSON 形状。13 种关系示例、文字和周单位可表达，15 组格式反例被拒绝。仅文字形状不接收结构。过期原段号及倒置上下界仍可能符合声明形状，分别需真实来源核准与数值比较。该结果不证明现行应用可发送或执行新工具，也不代签三协议、模型自主调用及实窗效果。

### 2026-12-30 现役载体核对与待裁决建议

基线 `4ffbbdf0`。原 §31.7 明示存储与生产切换尚未确认。现役 `StoryTimeTool.analyze/4` 只绑定本轮已供给原文、核版、调用纯 `StoryTimeline` 并返回 conditional_time_analysis；没有可跨会话纠正的时间关系资产。现役人物经历则由明确成功的工具观察进入 `authoring_session_messages`，`ReadingProjectionRepo.recorded_passages/2` 按作品及真实章定位选取，领域负责当前原段重核和作者纠正优先。现行 `memory_items` 是正式设定、伏笔、风格与约束的条目，默认 confirmed，不宜把主创的条件解释伪装为同等正式事实。

建议先沿 §9.5 的已定方向，**复用实际成功提交的工具结果作为明确的关系记录**，以本书真实两端、原段/版本、条件、解释与独立关系身份为边界；纠正/撤下保留实际回执与版本，只取当前有效结果。选择文档已定的文字或结构，不强制建事件表；沿现役回读、短引用及源版本机制，在当前创作位置相关时提供，不从普通回复、假设或隐藏思考自动抽取。应用计算复用 StoryTimeline 的适用关系（新增的已确认计算语义才补领域能力）。具体引用形状和局部查询待核，不直接复刻人物经历字段，更不每次扫全书。

对照备选：若已提交工具结果确实无法稳定按关系身份跨会话查询、纠正独立来源，或真实规模的热路径代价经测量无法接受，才评估独立最小时间关系存储。保留现行 15 直至替代能力通过实际验收。此为落地建议，不是作者裁决；先确认载体方向，再按本任务完成最小真实纵切，不增数据库、Hook 或批量抽取。

### 2026-12-30 对照 12-29 已定设计及规模边界（设计审查，尚未裁决）

不重新设计时间能力。12-29 的 [动态上下文 41](../../../docs/design/notes/2026-12-29-dynamic-context.md#L354) 要求当前目标相关的有据关系主动供给，[作品方向示例 07](../../../docs/design/notes/2026-12-29-work-direction-context.md#example-07) 已展示潮汐牌的时间条件及人物知情不确定项；[身份核对 18](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#L150)、[事务 22](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#L167) 与[完整性 31](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#L166) 已定独立纠正、证据和有效性、计算结果与关系分别处理。四项工具声明已在[实际能力消息样例](../../../docs/design/notes/2026-12-29-current-capabilities-messages.md#tool-36)逐项展开。缺口是跨会话的有效关系资料如何保存、局部检索、读取后自动供给，并不是新的工具设计。

逻辑上，建议把需独立留存的时间关系明确为**作品内有出处、可修订、可计算的模型整理资料**。原段、正式世界规则、作者取舍、人物经历与规划各归原主，关系只持两端的可辨身份及相应来源、条件/范围、自然语言或已定结构、当前版本及作者局部决定；推算在需要时用有效输入计算，不存第二份真相。不要求全书建事件档案、全量时间轴或自动抽取。新增/更正/撤下/作者纠正仍用已定四个入口。章序移动不等于故事时间变化。当前作者只要求讨论不产生持久化；尚未采用的稿不得混入正式可用条件。

以现有开发库只读核数（WAL 0，未改库）：百章作品 canonical 历史 7,531 行，其中 tool 行 2,267，消息 JSON 共 28,315,697 字符（SQLite length，非字节或实际 I/O）。现有人物经历读口按 work_id 找消息，再 json_each / json_extract 过滤，EXPLAIN QUERY PLAN 实际为 work_session 索引定位作品、逐消息扫描 JSON blocks；没有按关系身份/端点的索引。若每次创作都复用这个查询形态，规模随会话累计增长；不能以百章数据线性估算实际千章延迟，也不能把只读 SQL 查询计划当性能测试。因此原建议仅复用真实提交回执、来源、版本和纠正机制，不主张把 canonical 全量回放用作每轮取材热路径。

载体对比：canonical 消息是不可改写的执行来源，适合追溯，按作品扫描不天然满足局部读取；interactions 已有 scope_ref/source_ref 索引及取舍版本链，但其语义是作者可见交互/已提交裁决，需确证适合 AI 时间解释而非变成通用资料桶；memory_items 当前是正式条目，review_findings 是可替换后台结果，均不可直接冒充有独立权威/撤销历史的主创解释。新建独立最小关系实体也有索引、生命周期、事务维护成本。建议先定独立**领域资料**与局部读取契约，再决定物理载体：可用既有明确的同责业务记录时复用；不适合时，一份按作品、关系身份和真实相关入口查询的最小资料及原回执原子提交，避免业务查询从每轮聊天记录重建。暂不冻结表、字段、索引、关系图或查询复杂度承诺，实测以千章目标的局部查询和真实续写为准。

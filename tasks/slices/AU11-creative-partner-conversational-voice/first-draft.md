# AU11 · 独立起稿、写前章位与题名

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　doing

**本步结果**　04 和 17 核写前位置、题名。无纲可写，自检以实际合并稿为准，作者只收到一次。 创作分工随稿联验。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="new-prose-instructions"></a>

#### AU11-4 · 17 独立起稿（2026-12-28 整体定稿）

**四层落实与验收**　同一位置分别试无纲直接起稿、先拟工作设计再写和最后改一句再交。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创先认准章位，成稿后按读者顺序自检。 | 场景承接前情，推敲过程不混入正文，作者只看到实际交出的版本。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [04](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1591) 只准备，[17](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose) 提出交稿。[自检](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#chapter-self-check)按[动态声明](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-instructions)只提交本版判断与依据，按 [同版交付](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery) 续办。 | 已核位置题名不重填。待检、已收判断、已交付的反馈可辨，待检不发正式题。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 给当次委托、题名来源、可用材料和实际待交稿各页。 | 改稿后只沿用仍成立的判断，缺页能补读，最终版检查覆盖完整。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 按原委托核版本、覆盖和修订次数。交稿不自动入书。 | 最多两轮自主修订，最后一次仍复核。无合格版本时如实停下，不换稿重计。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　在真实工作台中断后重开，用 [25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) 读回。核合成稿、检查引用、交付原件逐段一致，恢复只交一次。与[自检任务](check-and-deliver.md)同验。

**核对依据。** [VS-00M §20.1 工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose)及[七个声明样例](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#new-prose-examples)。2026-12-28 按本机现存的第 100 章实发请求和配对回执核对。第一次起稿在前章后拟建，带工作设计，只交稿。后续把未入书稿当正式章整体修改，未找到正式章，读回交付原件后才沿稿改对。另一次起稿按全书章号交稿并等待确认，回执显示当时未正式写入。见[原任务的百章记录](../VS00D-G-GAP-RECONCILIATION.md#L4839-L4844)及[B92 证据边界](../B92-creative-capability-effectiveness-audit/tool-evidence.md#prose-tool-100)。以上是现行工具的样本，不能据此判定每次起稿、后续采用或新设计已验证。

**写前章位机制已确认，未实施。** [方案 C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#prewriting-position-policy)及[场景对照](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#prewriting-position)。[B92 实际请求](../B92-creative-capability-effectiveness-audit/tool-evidence.md#prewriting-position-samples)区分未核原位置、重复填写已核目标和直接成功。先对照 04、05、07、17、25，核位置和题名分别来自哪里。用相同目录下写第六章、只追加第五章及只讨论三种委托，核应用只依结构事实提供选项，主创理解原话并作选择。核位不增加语义解析工具、关键词判断或专门识别意图的模型请求。必要的 05 定点查证仍可正常往返。以第 31、70、86、100 章的历史差异和原第二章空章复验为对照，验证写前选项已实际供给、无需重填技术字段、普通顺写不多一次选位、缺依据时先取得有效回执。区分选错原件、提交被拒、重复发送正文、实际误投与需要作者补充的次数。保留同轮换章、跳写、插章、写作中目录变化和纯讨论。只读原观察材料，按原验收条件核新行为，不以统计替代实稿核验。

<a id="baseline-g1-regression"></a>

**2026-12-30 G1 相关回归差额（待归因，未关闭）**　从基线 `95b2ab75` 到 G1 首个实现，相关 210 项中 5 个失败；在独立 BEAM 进程加载该提交的原实现及原测试，不改当前 Git 工作树、不另建库，143 个旧相关测试复现同样 5 项失败。具体：`outline_integration_test.exs:390` 写入后仍返回标注 stale 的拟写目标，测试预期 nil；`:468` 无底稿时仍供应 create 分支，测试预期无工具；`authoring_agent_test.exs:1227` tentative-first gate、`:2452` 缺章位补读、`:5181` 作者原文新章，均在旧工具声明断言处失败并使测试委托失败。现阶段证据证明历史回归差额，不单凭断言推断实际作者必然遇到缺陷。先对照现行章位方案 C 与 [05](read-location.md)、[26](verbatim.md) 的真实作用，区分旧强制 gate 测试是否应随已定契约迁移，以及仍有真实错误的作用；不下调原验证要求、不因 G1 状态变更重复登记已知 BUG。沿本项写前章位和交稿路径处理并复验。

**15:35 复核收口。** 剩余三个失败均可在 bf958658 重现。现行章位方案 C 明确允许应用核合法新章位置，已有章仍需完整底稿，正式采用前不得写入正文。退役硬性先读目录和人工移除工具的两项旧流程测试；在原同书取材交稿用例直接起稿，保留异书隔离、取材绑定、未采用不入书；在已有拟写章互斥测试核真实 `chapter_seq` 未读底稿拒绝及 read_chapter 反馈、随后合法交稿、错目标和同批授权拒绝。保留原有独立 Agent 拒绝补正能力测试。两个受影响文件 148 项零失败，不改生产实现、不降低业务保护。前两项历史差额已由真实 stale 标志与原文新章迁移处理。真实模型/桌面仍待验。

**原起稿指令已定，按交付衔接方案 C 调整的[17 号指令和动态分支](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#write-new-prose-handoff)已整体定稿。** 按 [17 的新写、内部稿复用与补正](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose)及[七组样例](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#new-prose-examples)落实下列步骤。首步核实际请求中目标已选时省去位置，可选时只给一个值，交整份正文前能够发现需要查位的情形。保留每项原件、取材、交付、确认与正式事务的独立证据。G1 排期不变。样例不代签产品验证。

1. 核 Application 在同一主创请求中给出的声明、作者目标、可见取材与目录事实。保留开篇、顺写、跳写、插章、开新卷、空位、空章及已读空场。不把取材目标、拟建章与真实稿件混用。已核位置和题名无需重抄，未绑定时选择仍需明确。另起独立备选与沿指定稿修改分开。不能借备选绕过已有正文、手改或限定范围。 对照普通顺写、已选新章但只有暂名、已选有名空章，核同一只交稿要求下六、五、四个必填字段是否恰当。插章以整处位置为单位，已核位不再重填两侧引用。工作设计已核位但本稿未沿用设计时不强填设计引用。作者原话指定的名称由主创照用。
2. 用真实请求和后继结果核直接交稿、内部试写后原样交付、只改内部稿后交付、单项及组合补正、部分成功与中断回查。核对目标、完整原文、换行、实际取材、设计版本、确认与写入结果，不靠操作名称或实际调用次数代签。跨会话原件可读时仍不得越权沿用私稿、临时位置、失败引用或作者授权。历史压缩恢复和暂不归章的独立稿资格仍需分别核实。 章稿按[自检方案 C](../B56-quality-maintenance-gates.md#pre-delivery-self-review)核交付与已检版本一致，特别核最后一次同时修改并交付的实际合并结果。 首次 `deliver` 为请求交付，不能用待检结果提前获得已交原件、正式题或等待资格。待检时同一稿不再开放 17 重交、新建和补正。真实交付后沿应用事实进入读稿、确认及后续操作，不再配第二个工具回执。
3. 由真实 Tauri 从“写给我看”到作者看到原件、改口、指定版本接续和按授权入书，再核下一场是否接住前文后果与新的取舍。明确区分待比较稿、已交未成题、等待中和实际已入书。跟随 B71、B42、B92 核声明、同次取材、实际行为和作者负担。沿稿入口及 05 的操作选择随 18 具体设计核齐，不能只换工具名或同时提供重复入口。
4. [17 接入交前自检的指令调整稿](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#write-new-prose-handoff)已确认。以原七例核分支和交稿选择。`e24314b7` 加当前文档范围的 108 个参数输入由现有纯校验及 Ajv 交叉核对，未接入运行时。沿第 31 章补正、第 40 章原样转交、第 63 章随稿确认、第 96 章最后一次改字，核原生回执、最终应用事实和原件的真实因果。 新稿交前沿 18C 整体自修见[原交付内的实施步骤](rewrite.md#new-prose-rewrite)。

**2026-12-31 直接起稿接入同版复核。** `create` 请求交稿改为先准备实际待交章稿，复核后沿原调用和现有事务交付。退役直接发布，已登记的确认题沿同版交付回执进入后续问答。复用既有起稿、手改、大纲和工作台用例。随 [B95 自然接回](../B95-long-history-bounded-supply.md#continuity-recovery) 核直接起稿中断后继续复核同一版。题名、其他修改形态和各工作形态仍按其原判据核验。

<a id="chapter-title-review"></a>

#### AU11-4 · 04、05 的题名要求（2026-12-28 方案 C 已定，2027-01-02 04/05 机制已实施，待实窗）

[方案 C](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#title-timing)沿[17 整体定稿](#new-prose-instructions)判断何时确实需要卷章名。保留 [B92 题名实证](../B92-creative-capability-effectiveness-audit/tool-evidence.md#prewriting-title-samples)中的三次同名、重复键层级和场景短称反例。先对照同一拟建位置上实际发出的 04、05、17 声明、执行输入及回执，核清无题位置和带题成稿的不同要求，不能靠先建章、占位标题或额外语义解析取得资格。

用空书开篇、新卷、已有空卷、插章、空位、已有章及带场景设计核定。真实 Tauri 核对只显示位置、暂名、正式名、成稿改题及原始设计回读。用主创实际行为核无题准备、直接起稿、作者指定题名与改意，位置变化仍按原条件复核，既有材料、工作设计版本和作者手改不能丢失。核查普通顺写没有增加必经步骤，原队列不变。

2027-01-02 机制 checkpoint：见 [G1](../VS-00G-fact-inventory-run/G1.md)。04 v3 支持无题准备、顶层可选暂名和确实核定后 next；05 v18 只核位置。实际 Stub 原生调用已证同一章无题/暂名分别成立、真实动态交稿引用、改正式题名与作者手改仍保留当时工作设计；准备阶段不建正式章，正式采用才写入。17 仍用现役聚合 propose_prose，真实本地模型 HTTP 和实窗需同批验收。



| 谁要什么 | 先接入的现有路径与依赖 | 真实工作台上的判据 |
|---|---|---|
| 04 内部准备与直接写作 | 从[既有章准备](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L89-L151)核实际章位、资料和当次有效引用，衔接[题名](#chapter-title-review)、[17](#new-prose-instructions)、18 及随稿回读 | 同一委托能直接写，也能先推敲再交稿。工作设计不生成作者确认义务。后续正文已改，不能把旧设计当成事实。跨会话可回查来路，不继承临时操作权 |

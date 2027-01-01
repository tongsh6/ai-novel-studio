# AU11 · 完整章稿自检、修订与同版交付

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

与总任务的对应场景共同核对。整体范围及历史结论见总任务。

<a id="chapter-self-check-delivery"></a>

### AU11-4 · 主创自检结果提交（第五组，2026-12-29 工具级指令整体定稿）

**四层落实与验收**　直接交新章、沿稿改、最后一步改字并交稿，均从应用合成的实际待交版检查。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 同一主创通读并逐项判断。必要时自主修订，最多两轮，最后改动仍复核。 | 只剩可选润色可交。明确要求仍写反或原文受损时，不拿问题稿冒充完成。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [自检](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-instructions) 只提交本版判断及 `refs`。[17](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose)、[18A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#append-prose)、[18B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#revise-prose)、[18C](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#rewrite-prose)、[18D](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#format-prose) 走 [同版交付](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery)。 | 缺一项或错引能定点补，不能交检查时顺便改稿。准备成功不先公开或出题。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 给真实合并稿、已覆盖页、接点、作者要求和可选原件。按 [完整审读](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-coverage) 更新待核范围。 | 核 E01–E37，缺 E25 不重填整表。换版后保留仍成立的判断，重查受影响处。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 核版本、权限和依据覆盖，提交前确认真正已检版本。重试不重置修订轮数。 | 没有合格稿时停止受影响部分。恢复不偷换旧稿，已交只形成一次交付。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　逐一用五种成稿方式核原始输入、准备回执、同一主创实际所读、判断、交付及 [25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery) 回读。长稿中断与[容量恢复](../B95-long-history-bounded-supply.md)同验。

**todo，工具指令、覆盖复用及交付衔接已定，尚未实施。** 作者确认[第五组独立职责](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#chapter-self-check)，定名 `submit_chapter_self_check`。沿[同一委托](authoring-cases.md#four-layer-handoff)与 [B56](../B56-quality-maintenance-gates.md#review-return-choice) 共用证据。AU11 负责工具声明、接收、反馈与交付衔接。B56 保留自检覆盖、修订及停改后的判断要求。未增加授权或独立后台流程。

1. 按已定[最小输入方案 C](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#input-comparison)核漏项、同一问题涉及多项、一项有多处问题及同版补交。同一份[《船票》短章](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#minimal-example)对照类别与说明分列、按类别分组、用类别直接填写结论，核漏 E25 只补该项及第 96 章两处错误不能一并误判解决。[自检依据方案 C](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-refs)已确认。对照第 84、96 章同号异稿和第 71–72 章有效取舍复用，核原文所示选项、实际请求与引用还原能否一一对应，能否只补错引而不重填整表。按[定稿工具指令](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-instructions)核实际名称、动态可选项和结果。沿 Application 核真实委托、版本、权限和供给，普通讨论、仅查旧稿、尚未准备交稿的试写及后台整理均不开放。
2. 沿 17、18A–18D 核直接交稿、沿稿修改和最后一步改字的真实时序。用第 66、67 章核只读过占位稿不能代签新文字，用第 96 章核两处错误是否均有依据并在实际新稿复核。收下自检判断不能改正文、产生作者可见交付、发确认题或正式采用。恢复时不凭旧结果换稿，不因重试重置修订次数。
3. 随 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 核同一主创的实际后继请求、同版覆盖和结果回流，再从真实 Tauri 核交付原件及接续。沿 [B92](../B92-creative-capability-effectiveness-audit/tool-evidence.md#seven-tool-comparison) 保留作者重复说明、漏改、误交和操作负担的对照。
4. [本次指令及反馈](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#self-check-evidence)已确认。用《船票》核首次判断、只补 E25 和改后复核。声明先按整次调用校验，区分原调用未保存和本次已有部分实收。复核 `issue` 漏影响、`missing` 误填 `revise` 等错误，回执的原因和路径应直指原字段，不能诱导补第二种结论。

**2026-12-29 · 静态核对，基线 `e24314b7` 加当前文档改动。** 按[完整声明与核对结果](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#self-check-evidence)比较 43 份输入，现役纯校验与 Ajv 结论一致。多分支失败时通用诊断会误导主创更换结论，已纳入第 4 项，按定稿做法接入后复验。未实施、未运行模型与桌面验收。

**[分段覆盖与结果复用](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-coverage)按方案 C 定稿。** 沿 [B56](../B56-quality-maintenance-gates.md#review-return-choice) 及 [B95 容量恢复](../B95-long-history-bounded-supply.md#continuity-recovery) 核对同一待交合并版的后继请求、真实缺口、跨页衔接及有效依据。对照同版只补 E25 与改稿后必须核准新的待核范围。不能用旧引用的直接命中数锁死复核范围。真实主创、实发和桌面交付仍需分别核验，未启动实施。

**[17、18A–18D 与自检的交付衔接](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery)按方案 C 整体定稿。** 基线 `e24314b7`。当前原件供给和确认依赖已交付的原生工具观察，不能仅把首次回执改成待检。随五项核对原请求、原生配对、合并成稿、自修资格、同版提交、原对话与共享阅读、后继查稿和确认的真实来源。覆盖原样交、最后一次修改并交、旧题替换和失败恢复。沿[对照场景](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#handoff-proof)核待检稿不提前可见、独立多稿不误合并、交付结果不漏不重。未改生产契约或运行路径。

<a id="handoff-integration"></a>

#### AU11-4 · 从准备一份章稿到作者读回同一版

**todo，2026-12-30 完成交付设计复核，未实施。** 按[五项工具和自检的整体复核](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#handoff-audit)在本任务推进。这里是六项操作共用的实施步骤，各工具小节保留各自的入参、真实反例与完整闭环。与当前 G1 的作品、方向、会话和委托依据衔接，不改变队首。以下每一步核真实模型请求、作者操作和 Tauri 结果，前一步通过不代替后续步骤。

**2026-12-31 实施 checkpoint。** [G1 合批](../VS-00G-fact-inventory-run/G1.md#g1-direction-and-final-review) 已验严格选区及同一内部稿最后修改后的全文供给、核查与实际交付。原样转交工具已退役同时带修改的分支。新章直接交稿、其他修改形态、长稿跨页覆盖与依据复用，以及检查完成后提交失败的独立恢复仍有实施和验证义务。

同日 [G1 接续合验](../VS-00G-fact-inventory-run/G1.md#2026-12-31-委托接续与中断恢复合验) 发现普通引用局改走旧直交。沿[局改原任务](local-revision.md#revise-prose-review)收进主创同版审读与交付，并在桌面核到已审合成稿、唯一交付和正式采用同版。直接起稿在《代笔》第 1 稿仍走直交，沿 17 的原任务继续落实。

[后续 G1 合批](../VS-00G-fact-inventory-run/G1.md#g1-formal-prose-review)统一现役正式章修改和分段的交付入口。作者确认的同版误判更正沿原自检工具接收，引用原判断与现版原文，前后记录可追溯。回归以实际仍待修的问题和最终交付为判据。

<a id="real-review-20270102"></a>

**2027-01-02 第8章《蓝绳》真实原始 HTTP 交换复核，基线 `7b98ce99`。** 原始请求与响应源 `log/llm-calls/dev/2027-01-02.jsonl` 34–49（同 turn、call_id 与后继工具回执配对），全部 HTTP 200，HTTP 成功不等于工具成功或交付。

| 请求行 | 实发、模型响应、应用回执 | 归因 |
|---|---|---|
| 34–36 | 34 发题，35 实发 resolve_author_question，模型选 agent_decided；36 回执 ok、应用注入 closed（covered）、原主输入和具体安排 | 24 此分支真实走通；不冒称其他分支通过 |
| 36–39 | 模型三次读错章节 UUID，现有接口返回 unavailable；4、3、5 章真实读回 | 模型选择和重复求证；另核 05/07 实际定位供给，不用关键词补丁 |
| 40–42 | 40 prepare_chapter_work 多传 design_note，被 schema 明确拒绝；41 合法改正，真实创建位置为第8章；42 propose_prose/create/deliver → prose_prepared，未交付 | 起稿定位和拒绝保护正常 |
| 43–45 | 43 未供给 propose_prose，模型重复调用被拒；44 自检实际收到31项、缺6项（E03、E04、E14、E15、E16、E19），另有一处章尾重复需修；45 供给 revise_prose 并成功改 t83 | 同版门控与局改生效；指令接续不充分 |
| 46–49 | 46 新版自检实发全37项，模型只交13项，缺24项且未报阻塞问题；47 未供给 revise_prose、48 未供给 propose_prose，均 tool_not_offered；49 无新稿 | 非交付错误放行，模型选错当前动作；应用未按已定分阶段描述引导、换版后清空旧判断（ProseReview.record_observation），跨版本复用与逐处旧问题追踪仍缺；不能仅因新稿未报问题而认为已复核旧问题 |

当前 checkpoint：沿[定稿的四段与动态分支](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#self-check-wording)，在现 ProseReview 按首次、同版补缺、修订后复核与到限状态生成实际说明和反馈；不放宽同版自检或真实交付门控。沿[§13.5 复用边界](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#coverage-reuse)另继续核明确来源的旧判断复用、跨版本问题追踪、长稿覆盖。真正已确认仍适用的局部判断才能复用，不把旧段号、同文或模型未报当确认。用户可见原件及跨会话恢复必须在合批实窗验证；本次不冒签整个 AU11-4。

**请求资源分布（35–49 行，实际 usage）**：15 次响应总延迟 816.823s，首 Token 时间之和 739.124s（90.5%，不等同全程 CPU 耗时）；累计输入 2,187,018 tokens（含重复与 965,664 cached_tokens）、输出 41,065 tokens。单次输入由 118,242 增至 162,513。关题/读章/定位/起稿/自检修订/错误接续及结束分别 96.378 / 122.674 / 134.607 / 217.081 / 172.050 / 74.033s。核长历史、缓存命中变化及实际取材沿 [B95](../B95-long-history-bounded-supply.md) 现有任务，不将一次日志直接外推成缓存根因。

**2027-01-02 工具指令 checkpoint 已实施。** Contract: §12.1/12.5。Invariant: 实际剩余要素、同版已收、修订轮次和交付回执边界不变；未开放的正文操作仍拒绝。Boundary: `ProseReview` 原供给/反馈 owner，不增加协议字段、表或并行状态。Consumer: 主创实际自检工具说明与原自动交付链。Proof: 复用 `authoring_agent_test.exs:5085,7089` 两个既有场景组，直接核真实送入主创的说明、补缺/复核分支及原稿与正式采用不变量，**3 tests/0 failures**，`mix format`、`git diff --check` 通过，现有 dev SQLite Sandbox 回滚，未新建库。Acceptance Driver: 继续按本任务真实 Tauri 合批自然交互，比较原始 HTTP 交换、实际回执和成稿，本轮未启动。Exploration: 本步不物化新作品要素，不新增阅读入口；上一版判断复用、问题逐处核实与长稿覆盖尚未完成。

**2027-01-02 §13.5 实现复核（待设计裁决，不改变现行工具协议）。** `AgentTools.exec_revise_prose` 以原待交稿调用现有 `ProseTool.revise_reviewed`，有实际修订位置与操作，但下一次 `ProseReview.prepare` 只留下新合并稿、版本、origin 和轮次；`record_observation` 对新 snapshot 清空 checks。历史实际判断仍在同源 tool result，不必新增表；`corrects` 仅适用同一版误判，`checked/unrelated/missing/issue` 的 refs 只能引用当次有资格的原文/材料，现无明确指向某条跨版待复核问题的关系。如果同一 E 编号有两处问题，仅凭新一版声明 checked 或一个片段变更不能证明两处均已解决。建议保留旧判断出处与真实修订操作沿同一 replay 链投影，先不自动复用无法证明的判断；旧问题按现有 check_ref 逐处供给，由新判断明确关联所复核的旧项并引用新稿有效证据。若要让应用确定性核对该关联，需裁决是否在现有自检判断上允许可选的旧问题引用（不是通过标志、第二套工具、额外确认或检查表）；不扩大同版 corrects 的意义。待定前不放宽交付、不把同 E 编号视为旧问题已解决。

1. **先跑通一份新章。** 对照[17](first-draft.md#new-prose-instructions)直接写给作者看和第 40 章原样转交。核现行 [AgentTools](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1388-L1482) 分流，复用真实会话保存与交付交互。先得到可恢复的待交版和一次准备回执。把实际合并稿给同一主创，核实 E01–E37 与逐处问题、收到判断和继续原交付的因果。作者只看到一次实际成稿，待检期间不提前显示交付或触发交付后的 Hook。交完可沿 25B 查同一原件，正式作品仍未改变。
2. **核五种合并与自修。** 用[18A](append.md#append-prose-review)核旧追加未采用和已采用的两种接法，[18B](local-revision.md#revise-prose-review)核已提交手改、只改选区和题文同稿，[18C](rewrite.md#rewrite-prose-review)核多场空位和整写后只改一句，[18D](formatting.md#format-prose-review)联 [B90](../B90-application-formatting-capability.md#format-tool-delivery) 核预览、实际调整及同版重建。按原件和同一底本还原作者看到的最终效果，对齐自检实际收到的内容。交付前跨工具修正保留同一原范围、交付选择及轮次。核已过上限、只需补漏、补正和稿件回退。
3. **核读不全、改口和中断。** 随 [B95 §6](../B95-long-history-bounded-supply.md#continuity-recovery) 核待交版缺中页、跨页、断线和重取，必要时查现有读口能否提供绑定同一版的续读。不能借用已交稿或内部试稿身份。对照 23A 回答后只补依据、明确换稿、停止、作者已发送手改、未发送编辑。实际底稿能重获才继续。分别在准备后、自检已收后和提交结果未知时恢复。只续缺的工作，未知不重交。
4. **核已有消费者。** 随 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire) 对照历史原生消息与真实交付来源。核 [25A](find-manuscript.md#delivery-search-review)、[25B](find-manuscript.md#delivery-read-review)、按原件修订、[23B](confirmation.md#delivery-confirmation-review)、原题替换、等待与终答、[27A](author-decision.md#accept-delivery-review) 和 [27B](author-decision.md#discard-delivery-review)、原对话及共享阅读重开。用第 63 章检验原题未提前关闭，已登记不重问，已交仅缺题不重交。核作者明确要比较两份和仅重试同一稿。处理真实委托中的其他独立结果，不让一份失败吞掉已完成的稿。
5. **最后看后续还能不能写准。** 随 [B56](../B56-quality-maintenance-gates.md#review-return-choice)、[B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 和 [B92](../B92-creative-capability-effectiveness-audit/creative-value.md#authoring-value-cases) 共用[第 44、62、96 章原始对照](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#handoff-observations)。核作者不再代为拼稿、纠正同一事实或找回旧改动。对照第 70 章有意放慢节奏、作者后来改变方向和下一章实际沿用。核供给、模型行为和作者结果，保留失败及缺证。

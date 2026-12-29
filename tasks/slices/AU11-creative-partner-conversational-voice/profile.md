# AU11 · 作品定位与读者简介

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　01 读取本书已有概况与正式规划，02 只提议改动作者指定的概况内容。先用只改简介核对揭示范围、原目标与手改保留。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="profile-only-delivery"></a>

**四层落实与验收**　作者先看这本书的方向，再要一版不泄露结局的简介。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创区分给读者的介绍、给作者的故事方向和已写事实。 | 能保留悬念，作者只想讨论时不交稿，不编造卷数或篇幅。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [01](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1344) 按索引查正式节点，[02](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1377) 只提本次所改字段，概况与全书纲分开。 | 读索引不等于读完内容。只改简介时回执不包含目标变更。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 提供正式当前概况、已有规划入口和所选手改版。 | 无纲可直接拟稿，已有稿重写时保留作者手改和未涉及字段。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 核所指概况版本，随稿 [确认](confirmation.md#planning-confirmation-check) 与直接试读分开，已有明确决定按授权办理。 | 同稿不重问，采用后只改指定字段，拒绝或取消保留原概况。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照只改简介和只改全书目标，核交付、题面、正式概况与下一请求，读者可见内容不混入内部走向。


| 谁要什么 | 先接入的现有路径与依赖 | 真实工作台上的判据 |
|---|---|---|
| 01 核本书原计划，02 只改给读者看的简介 | 从 [Application 档案读取](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L810-L888)的 profile、outline、正式当前版和指定交付稿区分来源。先查已有概况再只提一处变化。按原对象把 reader_blurb 与 03A 的 story_arc 分开核，复用原领域事实 | 同书换会话能读已定目标。读完索引仍未读节点。简介不泄底、不覆盖全书走向。手改与未涉及字段保留。选择或拒绝后重开，核实际生效版本和下一次取用 |

沿[第一组共用步骤](planning.md#planning-tools-delivery)核[01 查阅范围](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1344)和[02 概况提案](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1377)。再对照只改作品定位、没有设定篇幅及沿已提交手改修订。只交稿时回读原件，作者要求同时决定时与[规划稿随稿确认](confirmation.md#planning-confirmation-check)联验。已经交稿而确实漏问时只补题，结果未知先查回。

# AU11 · 末尾续写与两次接续

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　18A 合并原文和续稿后审读，核两个接点，采用只追加一次。已采用的上段不再追加。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="append-prose-review"></a>

#### AU11-4 · 18A 末尾续写（2026-12-28 整体定稿）

**2026-12-31 实施 checkpoint。** 现役正式章追加沿 [G1](../VS-00G-fact-inventory-run/G1.md#g1-formal-prose-review) 接入原范围自修、末版复核和同版采用。独立工具声明、同段接法及其他底稿继续按下列步骤核。

**四层落实与验收**　一章已有上段，先追加一段，再从半句接着写。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创沿原结尾续写，照应人物处境，不自行重写上文。 | 两个接点语义连贯，要求同段接时不另起段。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [18A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#append-prose) 只追加新增正文，读正式章末用 [07](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter)，读指定稿末用 [25B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-delivery)。 | 末尾未覆盖给补读入口，已绑定不重选。只受托续写不改题。另获改题委托且底稿合资格时，题文同稿交付。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 区分已采用上段和未采用追加稿，提供真实末尾、连接方式及合并待交版。 | 前一追加已入书和仍待采用时，下一次读到的成稿各只含一次上段。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 按底稿版本核原接点。按 [同版交付](../../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery) 查完整合成稿，正式采用只追加一次。 | 末尾换版不接错稿。重试不重复追加，前文与作者手改保持。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照分段接与同段接，逐段核旧文、两次新增、自检版本、正式回读及重开后的实际结尾。

**原设计已定，接入自检的[18A 指令调整稿](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#append-prose-handoff)已整体定稿。** [工具指令、参数与反馈](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#append-prose)和[六组示例](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#append-prose-examples)按定稿承接。[B92 追加实证](../B92-creative-capability-effectiveness-audit/tool-evidence.md#append-prose-samples)中保留漏交版本、多交题名、同文重传与实际错章。G1 仍为当前任务，不增加前置语义解析、每章规划或专门的提交检查工具。下列步骤沿原任务承接，当前仅确认设计。

1. **先让原件与动作配对。** 复用 Application 的真实请求、版本、已选位置、手改来源和当前读取。核 07 正式章末、25 指定版末尾及内部稿恢复，确认实际后继请求只给有权限的底稿及其效果。未绑定时选一个真实引用，已绑定且末尾可用才免填。保留作者指定旧稿、手改、已选区、纯讨论、空章起稿、另写新章、跨章取材、目标切换及过期反例。没有末页或只读时给所缺依据，不能让主创先写完再发现目标无资格。
2. **先核原文字节，再核作者看到的稿。** 在正式章末、多场尾部有空场、拟建章、原追加稿、可恢复的整份替换稿、手改版和内部版上分别验证。覆盖另起一段、紧接半句、末尾已有换行，原字句、空白、标点、段落与空场不变。拟建题文同改只交一份。沿追加稿续写只在采用新版时追加合并内容一次，不据此自动处置其他原件。核内部续写、原样交出、补正、已交未成题和未知结果恢复。声明、预览、原件回读与授权事务按同一目标和接法验。
3. **看下一场能否接住。** 用“照手改版往下写，先别揭晓身份”和“换回旧稿继续，后面的章节保留”核当前有效取舍、实际选用的材料和成稿，保留历史参考与作者改向。B71/B42 核原生请求与同源回执，B92 核真实创作及作者返工。实际 Tauri 看清目标、接续内容和派生关系，再核授权、取消、重开、已入书原文及后续取用。静态样例不代签。
4. 核普通续写、内部试写、原样转交、失败补正和同一待交稿自修的真实分支。原六个输入及两种新增场景见[18A 定稿声明](../../../docs/design/notes/2026-12-28-prose-and-structure-tools.md#append-handoff-cases)。首次交付明确选择，已绑定的待交自修只补末尾，不让同一稿重复提交。原追加按段接、本次半句同段接时，核实际两个接点、原文、全章审读、交付原件和正式效果。不能用准备结果推出作者已收到。

**2026-12-29 静态复核，基线 `e24314b7` 加本轮文档。** 六份原输入和两种场景的声明合计 156 份参数由现有纯校验与 Ajv 交叉核对。原文和新增文字两侧各有一个 LF 时，现有正式追加使用的领域拼接得到四个 LF，按已定接法应保留两个。沿本项第 2 步从应用组装、领域拼合到采用和读回复验。参数核对不证明真实交付或模型使用效果。

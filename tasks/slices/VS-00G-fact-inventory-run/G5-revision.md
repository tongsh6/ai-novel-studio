# VS-00G · 修订正式写作要求

[总任务](../VS-00G-fact-inventory-run.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　只为指定的正式写作要求拟修订稿，保留原类别和其他要求。对照 B101 作者直接维护，核对手改、正式换版及后文取用。


<a id="writing-requirement-revision-delivery"></a>

#### G5 · 提交指定写作要求修订稿（2026-12-28 作者确认工具级指令整体定稿，未实施）

**四层落实与验收**　作者只放宽一条全书写作要求，另一条同名要求和本章意见都要保留。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创辨认作者是否明确要修改正式要求，保持原类别和限制。 | 当章反馈不升级为长期改向，风格修订不改成创作禁令。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [09H](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-writing-rules) 读全指定条目，[修订要求](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#writing-requirement-revision) 只交该条新版。 | 缺片给补读入口，已有正式目标不走新增，直接编辑不强制交稿。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#template) | 带入原条、适用范围和作者选定手改版。 | 同名不同类能选对，修订稿未采用时原版仍生效。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 核目标类别、底版和真实授权，正式换版保留历史与其他要求。 | 作者已另行保存时旧稿不覆盖，能查已有结果。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照直接维护和委托修订，分别读回原稿、新条及相邻要求。换会话再写一段，核只改变作者指定的分寸。

**分工已按方案 C 确认。** 09H 查正式的风格和约束。新增归 11C、11D，对已有正式目标拟修订稿共用本入口。依[分工定稿](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#formal-entry-revision-scope)和 [B101 §6.2](../B101-author-direct-work-asset-editing/maintenance.md#revision-tool-comparison) 先核来源、授权和实际后果。[工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#writing-requirement-revision)及动态选项、反馈已整体定稿，未实施。

1. **先核正式目标及实际供给。** 基线 `e24314b7`，见[现行处理、方案取舍和调用对照](../../../docs/design/notes/2026-12-28-formal-material-maintenance.md#writing-requirement-revision-examples)。先对照第 39、45、70 章委托，区分本稿改写、持续决定与明确修订独立正式条目。核 09H 同一条的完整覆盖、同名风格和约束、旧版与不可写引用。与 11B 的世界规则及 11C/D 的新增选择互不冒用，不用一个标题或孤立关键词判定授权。
2. **由已读目标到真实交付。** 核原条、同一原条的未采用底稿及已提交手改、另外选用的材料三种引用。在原条已读、手改已绑定、须辨底稿、无其他材料及两条同名目标各有底稿时分别核参数和执行范围。未改的例外、情态词和作者用字保留。只看稿、请求确认及答后续写分别核，已有题未重复、交付已成而题未成不能重交。
3. **换版和重开。** 与 [B101](../B101-author-direct-work-asset-editing/maintenance.md#revision-tool-comparison)、[AU11](../AU11-creative-partner-conversational-voice/authoring-cases.md#authoring-tool-handoffs) 和 [B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery) 核工作台原文与修订对照、作者手改、真实确认、目标换版冲突、两稿互斥、取消、旧提交回查及同名异书隔离。移除仅适用于世界规则的误导性提示时保留其自身合法路径。验证一条正式生效后独立要求仍在，原章未改，旧版不能借迟到结果复活。
4. **作者可见结果。** 沿 [B71](../B71-provider-message-fidelity/wire.md#instruction-wire) 核真实动态声明、工具选择和回执，沿 [B42](../B42-model-behavior-evidence-tier/consumption.md#instruction-consumption) 核同书新会话的实际使用和下一场成稿。用母子重逢保留“尽量”及直接坦白的余地，用失忆对照叙述方式和承诺责任。真实 Tauri 从委托到读回及后继写作均待验，静态声明只核表达，不签收实现。

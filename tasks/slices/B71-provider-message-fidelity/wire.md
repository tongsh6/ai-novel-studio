# B71 · 主创与后台实际请求的保真

[总任务](../B71-provider-message-fidelity.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

与总任务的对应场景共同核对。整体范围及历史结论见总任务。

<a id="instruction-wire"></a>

## 指令到实际模型请求的保真（2026-12-27）

**四层落实与验收**　跟同一笔改稿的主创请求、当页后台整理和答后下一次请求。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 核共同身份的两种组合在各协议上的实际传输，角色和材料不混。 | 实发能逐段对回批准文本，后台不会收到主创的业务权限。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 对照 Application 声明与原生调用、参数、正文流及结果。 | 每次调用只配其真实回执，准备、自检和实际交付能分别追到来源。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | 按请求逐次比对作品、发言、选区、版本、可选操作与返回材料。 | 旧选择失效或补读后，下一次真实请求反映变化，内部构造记录不能代签。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 按同一操作核实际提交、作者界面、失联查回与重开。 | 已办不重写，协议结束不冒充事务成功。各供应商通过和缺证分列。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　从真实 Tauri 操作逆查请求原文、传输结果和正式现值。沿[同版交付](../AU11-creative-partner-conversational-voice/check-and-deliver.md)和[协议补证](../B82-b71-golden-slice-evidence.md)联验，模型是否真正用对另交[实际消费](../B42-model-behavior-evidence-tier/consumption.md)。

**todo，随 [AU11](../AU11-creative-partner-conversational-voice/roles.md#authoring-instructions-delivery) 和 [VS-00G](../VS-00G-fact-inventory-run.md#knowledge-delivery) 验证。** 复用当前 RequestIR、传输和工具交换。首个主创与后台回合分别对照定稿文本、当次真实声明及参数、作品与会话范围、授权来源、正文和工具观察、终答及重开结果。明确查到、实际送达及模型使用之间的区别。

同书改稿和异书同名时核材料未串用，旧入口指引不误导新工具，结果未知不报正式写入。按原 B71、B82 和 R19 义务分列各协议实证与缺证，不重复开服务或以本地一种协议代签其他协议。

随 [AU11-4 同版交付](../AU11-creative-partner-conversational-voice/check-and-deliver.md#handoff-integration)，依次核准备回执、同一主创实际收到的合并稿、自检调用及回执、已保存交付和原件来源。每次原生调用仅配一个结果。对照 [SessionHistory](../../../apps/novel_application/lib/novel_application/session_history.ex#L405-L494)、[等待凭据](../../../apps/novel_application/lib/novel_application/question_wait.ex#L60-L85)及[历史压缩中的问答保护](../../../apps/novel_common/lib/novel_common/request_ir/compaction.ex#L357-L382)对现名和原生回执的依赖。核有题、无题、局部自修后换题和中断重开。等待与实际交付看原交互，压缩后有据可查，不把确认意图当已登记，不能漏掉真实问答或给同一次调用补造第二份回执。

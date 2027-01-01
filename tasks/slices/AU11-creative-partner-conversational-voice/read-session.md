# AU11 · 回查本会话的原话和操作

[总任务](../AU11-creative-partner-conversational-voice.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

**本步状态**　todo

**本步结果**　08 恢复本会话中的原话和操作结果，旧指示不当新授权。不跨会话读取私有消息。

[完整场景与原验收范围](authoring-cases.md) · [原始裁决](decisions.md)

<a id="read-session-source"></a>

**四层落实与验收**　作者说“照我刚才说的改”，同一会话里既有引文，也有操作回执。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创区分作者原话、引用、自己先前的建议和已办结果。 | 能复述原限制，旧同意或台词不被当作本次决定。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [08](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#session-message-read) 回查本会话原话、原调用及配对回执，长结果按 [分页](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#model-tool-cursor) 续取。 | 能分清只收到了请求和真正完成。查不到时明确缺哪一段。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-author-request-messages.md#templates) | 保留当前委托和发言先后，仅带回所需原话和对应效果。 | 后续请求中补充要求仍在，不用作者重贴已可查内容。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 按会话身份和可见范围取原文。同书跨会话查交付走 [25A](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#search-deliveries)。 | 切换会话不能读取原会话私有消息，回查本身不产生授权或写入。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　对照本轮改口、长历史翻页及另开会话。核实际回传、后继改稿和正式记录，避免旧指示重复执行。


| 作者场景 | 第一步与接续 | 验收与反例 |
|---|---|---|
| 08 恢复本会话原话或调用结果 | 对照 [SessionHistory](../../../apps/novel_application/lib/novel_application/session_history.ex#L712) 及[原消息读取](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L782-L810)。核找记录、定点读取、长记录续页及整理后恢复。记录坐标沿同一命中使用 | 讨论与作者实际提交分清。拒绝跨记录混配、跨书和跨会话查私人发言。本书现行约定由 20 读，交付由 25B 读。原话存在不能代替本次授权 |

2027-01-02 机制 checkpoint：见 [G1](../VS-00G-fact-inventory-run/G1.md)。既有查询→同会话原记录→同版分页→原话资格路径；现有真实产品调用测试补验同书另一会话使用旧坐标、旧 cursor 均拒绝。拒绝反馈不再提示底层 offset。实窗和真实模型 HTTP 待集中验收，不提前结案。

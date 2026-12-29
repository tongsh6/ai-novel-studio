# B105 · 人物改口、即时重读与小传整理

[总任务](../B105-authoring-hooks.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

与 [G2 人物资料](../VS-00G-fact-inventory-run/G2.md) 共用作者改口。先按总任务核实际进度与原有派发。

<a id="hook-character"></a>

**四层落实与验收**　作者纠正人物住处后立即问“他现在住哪”，同时后台小传仍在整理。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创先按已生效决定回答。后台只提炼指定人物的有据内容。 | 无需等小传才知道新决定，不把尚未完成的整理说成已更新。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 前台沿 [09B](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-profile) 查阅，后台只用 `submit_review`。触发来自真实人物取舍。 | 正常改口能唤起即时重读与适用的小传工作，不要求主创再发整理指令。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#template) | 前台给有效新决定，后台绑定该人的当页材料和依据版本。 | 主创下一请求用新住处。旧小传仍在时能区分来源和时点。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 跟踪两项工作的完成结果，同一模型按资源协调，提交前重核依据。 | 后台未成功不替换小传，旧结果晚到不覆盖新决定。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　改口后立即查档再写一场，分别核决定、前后台请求、整理完成后的档案与正文。保留后台取消和重新打开的对照。


| 步骤 | 依赖和实施动作 | 通过条件与反例 |
|---|---|---|
| CP1 · 人物改口，**todo** | 按上述条件获实施授权后，在同一人物取舍触发点静态挂接即时重读与小传整理，同步替换该路径的旧调用。复用已有调度入口，分别跟踪在途任务。前后台在已选路由上协调同一模型的使用 | 取舍立即可查，只有小传成功提交才触发对应结果刷新。同一模型的请求不重叠，让路后前台能继续。重复、回滚、跨书同名、重整时再改口、已有正式小传均不误写 |

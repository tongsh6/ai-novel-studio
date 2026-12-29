# B105 · 并发、重开与旧分派退出

[总任务](../B105-authoring-hooks.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

须同时核到 [CP2](CP2.md) 和 [CP3](CP3.md) 的真实结果。

<a id="hook-recovery"></a>

**四层落实与验收**　CP2 与 CP3 均通过后，让同书和异书的整理、兑现核对、前台创作交错运行。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创按实际完成程度接续，后台不可替作者裁决。 | 一书中断不干扰另一书，取消整理不撤销已生效的作者选择。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 按既有执行器分派，资源无冲突的核对可先办，后台不借主创工具。 | 同模型互斥，独立工作可重叠。退出旧分派后无重复唤醒。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-capabilities-messages.md#proposal) | 重开按原任务、来源版本、已完成页和现行授权恢复。 | 只补缺项，旧领取不能确认新任务，不给前台过时的成功提示。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 分开正式提交、维护登记、执行和结果确认，失败按实际依赖隔离。 | 断连重开后已办结果唯一，后台失败可见且不重写正式作品。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　交叉核对请求起止、模型占用、任务领取和确认、两书档案及恢复后的正文。保留重开和过期结果反例后再验旧路径退出。


| 步骤 | 依赖和实施动作 | 通过条件与反例 |
|---|---|---|
| CP4 · 并发验收与退役，**todo** | CP2、CP3 均通过后，按[依赖与失败隔离](../B105-authoring-hooks.md#hook-dependency-proof)和[并发验收](../B105-authoring-hooks.md#hook-concurrency)核同书和跨书、多个执行器、前后台交错、断连及重开。退出旧分派、重复唤醒和全局等待条件 | 独立任务真实重叠，同一模型调用串行。前置失败时依赖项等待，独立项继续。重开只补未完成范围。只有单批成功记录不能签收 |

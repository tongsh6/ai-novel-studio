# B52 · 有界批量初稿与逐章恢复

- 状态：**todo（多个章节的初稿交付）**。当前设计见[逐章交稿与恢复](#逐章交稿与恢复)。
- 登记日期：2026-10-27；来源：`04a-planning-and-long-run` 的批量愿景与当前 `TaskRunner` 仅 sleep/checkpoint/complete 的桩实现存在差距，当前真实消费者只有导出。
- 上游：`docs/design/04a-planning-and-long-run.md`、[B39](B39-evidence-seeking-authoring.md)、[UA01-CP5-durable-agent-run-resume](UA01-CP5-durable-agent-run-resume.md)、[P1-word-count-audit](P1-word-count-audit.md)。

## 逐章交稿与恢复

**四层落实与验收**　作者委托连续写两至三章初稿，第二章中途叫停，重开后继续。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 同一主创逐章接住意图，遇到作者保留的分歧停下受影响部分。 | 不用每章重发要求，不自动定稿，不为凑数量越过停止条件。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 逐章复用 [17](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#write-new-prose) 与 [同版交付](../../docs/design/notes/2026-12-29-pre-delivery-self-review.md#review-delivery)，续改已有稿沿原版本操作。 | 每份完成稿独立可读，未交章不报完成，取消后不多交一份。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-author-request-messages.md#templates) | 保留稳定章身份、顺序、进度、预算和未完要求。前章试稿标明来源。 | 恢复第一请求指向未完章。前章后改时重查后文依赖，不混作正式前情。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-transactions-and-receipts.md#operations) | 按逐章结果恢复，核取消、剩余范围和预算。若要自动正式写入，另核[有界委托](B89-author-controlled-execution.md)。 | 已交结果保留，未知先查，重复恢复不覆盖作者手改或再写已完成章。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　对比连续交稿、取消及恢复后的原件和正式目录。沿[容量中断](B95-long-history-bounded-supply.md)看逐章接续，保留长批次原范围。

**必要性。** 作者已经确认连续几章的大纲时，反复发送相同的“写下一章”没有增加创作判断。一次指定范围、后台逐章交稿、可中断续写能减少操作，也保留逐章纠错机会。第一批用同一作品中两至三章的明确目标即可。批量并非 P1 十万字里程碑的通过条件，也不需要启动多个作家 Agent。[长跑设计](../../docs/design/04a-planning-and-long-run.md#统一运行的逐章交付)

**运行设计。** 由同一 AuthoringAgent 接收作者指定的稳定章身份与顺序、可做的效果、累计预算和停止条件。按本章目标在 SessionHistory/RequestIR 选材料，以 `propose_prose` 正常交付一章候选，再推进下一个目标。前一章仍待作者采纳时，仅在作者委托允许且来源清楚时作本批暂定草稿参考；若下一章的关键因果确实依赖裁决就等待。暂定材料始终不能作为已采纳正文进入正式阅读或导出。

**最小持久差额。** 现有运行段与 Interaction 能承载运行和候选交付事实，尚需把这次批次、每章目标、实际已交候选与未完成位置可靠关联。优先复用同一提交边界保存交付和单元进度，避免交稿成功却在重启后再次生成；完成、等待、取消、预算耗尽及失败要可区分。重开先读取已交付事实与当前版本，经合法恢复从首个未完成单元继续，绝不因备份一份旧 prompt 而重派。工作台沿现有时间线、候选卡、运行控制与阅读视图消费，不新建通用 LongRunner 平台。

**验收。** 三章中先交付一章后中断，重开只处理剩下两章。作者采纳第一章、舍弃第二章、保留第三章待定，目录/阅读/导出只有实际采纳正文。再核中途改目标、撤销或超预算后不继续发新调用。仅起草模式可独立成立；将某一非 critical 候选自动写入正式作品时才依赖 B89 对该效果的明确有效委托。

## 分期与完成判据

| 检查点 | 当代交付与退出条件 |
|---|---|
| CP0 · 作者指定范围 | 选定本书两个或三个稳定章节，说明只起草、顺序、预算与停止条件。核现有运行、候选和持久交付能复用到哪里。 |
| CP1 · 逐章交付 | 每完成一章就提交可单独审阅的候选和对应单元进度，作者可读、搁置或舍弃，原正式正文不变。 |
| CP2 · 中断再继续 | 第一个单元已交付后中断，恢复准确剩余章节；取消不重派，超预算说清已完成和未完成，旧版目标不被静默继续。 |
| CP3 · 作者裁决与成稿 | 逐章采纳、舍弃或保持待定。阅读和导出只看已采纳成稿。用真实 Tauri、实际模型和持久事实分别核验，P2 的总字数仍归 B53。 |

10 月的原任务记录可从 `git show f448832d:tasks/slices/B52-longrun-batch-draft.md` 查阅。该记录中的旧排期与 LongRunner 选型不作为本次开工条件。

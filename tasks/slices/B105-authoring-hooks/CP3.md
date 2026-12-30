# B105 · 读章后分页补查人物经历

[总任务](../B105-authoring-hooks.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

依赖 [CP1](CP1.md)。与 [G3 经历](../VS-00G-fact-inventory-run/G3.md) 共用同一读章场景。

<a id="hook-reading"></a>

**四层落实与验收**　续写中首次读到长章，后台逐页整理经历。页间作者修改原段。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 后台按本页证据整理，主创可继续写，不等待整章整理结束。 | 没有明确指代就不强归属，前台不重复承担后台翻页。 |
| [工具级指令](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 沿 [07](../../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter) 的真实读章激活，应用负责分页，后台只交 `submit_review`。 | 单纯采用或打开档案不额外调用模型。页间前台可以先用同一模型。 |
| [应用动态上下文](../../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 绑定原章版本、当页段落、人物依据与已完成进度。 | 同版接续不漏页。换版后不沿旧页位置继续，不串另一部书。 |
| [应用执行机制](../../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 写回前核来源和已有纠正，按工作归属提交。 | 过期结果退出，另有独立出处的经历保留，已否定归属不复活。 |

**[实窗验收](../../../docs/engineering/scenario-acceptance.md)**　CP1 后与[经历查证](../VS-00G-fact-inventory-run/G3.md)共用跨页案例，检查实际后台页、前台插入、改章后读回和下一次人物取用。


| 步骤 | 依赖和实施动作 | 通过条件与反例 |
|---|---|---|
| CP3 · 续写读章，**doing** | CP1 通过后，接入正文登记、读章激活、前台复用和长章逐页整理。和小传共用同一模型的准入，与 [B48](../B48-character-revision-noop-and-ambiguity.md#passage-attribution-delivery)、[B67](../B67-revision-aware-ledger-maintenance/revision.md#knowledge-revision-delivery)共核纠正和换版 | 采纳或打开档案不额外请求模型。前后页按顺序提交，页间可给前台让路。换版不能续旧页，后台迟到不能恢复被否定的归属，保留独立出处 |


**2026-12-30 实现。** 读章/选段观察随现役 canonical 提交，静态声明含原未读、已读就绪种类；队列只提供登记、旧领取失权、激活及释放，不再解析工具结果/正式效果。激活核同书、可达正文和实际 `prose_version`，共享 Domain 纯正文版本计算；旧版观察迟到不得激活新版，正式正文变动即失效旧整理及旧领取。前台既已处理且尚未开始的同一项需求继续复用；若后台已经提交前页，前台选一处不能消除剩余页。未新增“全章经历完整”产品标准或要求主创额外遍历。原按页确认、模型资源让路、作者纠正权威、晚到结果和独立原段保护不变。
- 实际事务反例：旧版读回生成，作者采用新稿，旧观察才落库，不会领取；新会话真实读新版才可领取，首页只供最新正文。长章第一页真实持久化之后，前台按普通作者要求整理一处，余页仍从已保存 offset 继续，独立记录/原文均可查。作者对经历的纠正及后台迟到沿 B48/G3 回归。
- CP2/CP3 共用 200 项受影响测试（185 application，15 persistence），编译/format/xref/架构/diff 通过；批量审查还发现 B48 的唯一来源选择在无当前委托的手动压缩请求中错误访问 goal，按真实能力缺省不上架写工具，既有压缩真实集成测试恢复通过。采用现有开发库 Sandbox 回滚验证，无新库/表/工作树/测试驱动。真实窗口、模型实际页间让路与重开见后续合批 CP4，不代签。


**2026-12-30 22:40–22:46 合批实窗（3fae108b）。** 真实交付原件后作者引用定稿，22:43:17 receipt 入书即登记 `unread_chapter`，期间未调用补查；22:43:29 实际 `read_chapter` 后转到 `chapter`。22:43:52–22:44:22 后台本地模型请求因作者继续交互取消；前台采用实读原章提交六处经历，22:45:14 刚让出资源的后台再次让路（status 0，0.110s）；前台完成后 22:45:46.302–22:46:27.859 后台真实 `submit_review` 成功，22 处结果，次页为空、队列确认；与前台选段投影为 23 处有效经历、没有给正式人物附加身份。实际 HTTP 时间线无重叠，原文 1008 字符不改，另一个作品四项未读不激活。打开档案没有独立模型动作。真实长章多页、换版迟到和页间前台保留进度目前二者是现有集成证据（200项），本次短章不声称覆盖真实长章或重启。实窗口成功说明当前补查、取消与恢复正常，CP3 仍待完整批次恢复验收。

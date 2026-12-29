# B55：风格对象与真实消费（触发后设计）

- 状态：**deferred（等真实风格编辑/版本消费者触发；不以固定 packet 先行）**。
- 登记日期：2026-10-27；来源：CA02 仍主要只有 STYLE_RULE/AUTHOR_PREFERENCE 记忆注入，`style_sample/writing_preferences/brief/feedback_patch` 的对象与版本消费未形成闭环。
- 上游：[CA02-writing-facts-context](CA02-writing-facts-context.md)、`docs/design/domain/23-style-and-author-intent.md`、[B39](B39-evidence-seeking-authoring.md)。

## 作品风格的适配边界

**四层落实与验收**　作者给一段样文，只要求这一场放慢节奏。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创理解声音和分寸，区分样文、偏好与正式规则。 | 作者没要求长期沿用时，下一章能按自身需要恢复节奏。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 先核 [09H](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-writing-rules)、已有样文和[作品写作要求](VS-00G-fact-inventory-run/G5.md)能否解决，不预设新工具。 | 能读取和复用时沿原入口，缺少独立修订、比较或恢复才记录具体缺口。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#template) | 区分本书、本场、作者长期选择和未采用建议。 | 换书或改口时不借用无权查看的样文，后继请求能查实际来源。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 样文提供不等于长期授权。正式换版沿原资料权限核准。 | 临时试写不改偏好，撤回后旧要求退出。 |

**条件核验**　触发后先用已有请求与成稿评审独立价值。获准实施时比较真实作者修改、请求和下一场文字，不按样文复现率判定。

维持独立风格对象治理的 deferred。本书已采纳的风格规则可由 read_archive 的 rules 读取，当前作者在会话内的写法要求进入实际请求。用一次“只在本章克制对白”核本章与后继章，区分任务内 brief、本书规则和 B97 跨书素材。出现真实编辑、版本比较或撤销后再核对象化需要。是否更像作者须由作者审读成稿，不能用命中字段或模型自评代替。

**2026-12-27 设计衔接。** 作者确认[写作风格与创作约束 35 项分工](../../docs/design/domain/23-style-and-author-intent.md#writing-implementation-scope)按方案 C 定稿。先核适用范围，再沿四类资料和原优先级处理。[G5](VS-00G-fact-inventory-run.md#writing-requirements-delivery)核本书正式写作要求与当前委托、局部反馈及作者决定。第 39、41 章说明要核准范围，尚不足以证明需要独立的样本库或整套偏好版本系统。下文旧实现背景不代表当前存在 `AUTHOR_PREFERENCE` 实发类型。沿原条件保留本任务 deferred。

## 1. 问题

当前 L4 已有最小风格记忆与规则注入，但这不等于风格对象体系完成：

- `style_sample`、`writing_preferences`、`brief`、`feedback_patch` 的对象、来源、版本和实际编辑/召回消费者仍需定形；
- 继续增加固定携带只能证明 APP 搬了更多文字，不能证明模型在需要时能查到正确风格证据；
- 同时也不能以“按需求证”为名将所有风格材料删掉：作者当前 brief 和明确写作约束属于不可猜测的 Base。

本任务只在真实消费者出现时拆分对象与消费，不把旧“对象化全部”当目标。

## 2. 启动条件与开工七问

### 启动条件

- 出现真实风格编辑、版本比较、作者修正或恢复需求；
- 明确哪个对象需要独立生命周期、为什么现有 memory/brief 不足；
- 具备 B39 的探索与证据回流，或先证明简单读取已足够。

### 七问

1. **Contract**：23 的风格对象、来源/版本、CA02 当前 STYLE_RULE/AUTHOR_PREFERENCE、B39 Base/Requested Observation 与作者当前 brief 边界。
2. **Invariant**：作者当前 brief 不被旧样本覆盖；风格对象有真实编辑/版本/召回消费者；tentative 不静默入 canon；新对象不是为固定 packet 而建。
3. **Boundary**：优先既有 memory/brief/source/version 与 application 读模型；persistence 仅在现有实体无法承载时论证；web/frontend 复用作者编辑与 why；不新建平行风格系统。
4. **Consumer**：风格编辑/修订、写作/规划模型、恢复与 why。
5. **Proof**：真实编辑→版本→后续真实请求或按需观察；旧版不覆盖当前 brief；样本/偏好/补丁按需要可读取并给出来源；无真实消费者不建对象。
6. **Acceptance Driver**：真实 Tauri 风格编辑、写作/恢复、版本对照与 why；产品验收感知逻辑 **no**。
7. **Exploration**：风格材料可从通用探索/引用读取，区分 Base 的作者意图与按需求取的作品知识，不新增固定携带段。

## 3. 预计 Checkpoint（触发后细化）

| CP | 范围 | 状态 |
|---|---|---|
| CP0 | 真实消费者与对象边界：sample/preferences/brief/feedback_patch 哪些需要独立对象，哪些继续走 memory/brief | deferred |
| CP1 | 最小对象/版本/来源与采纳链，作者当前 brief 优先级和编辑语义 | deferred |
| CP2 | 写作/规划按需读取与真实请求，恢复/why 与版本失效；不新增固定 packet | deferred |
| CP3 | 真实编辑、写作、恢复矩阵与旧文案清理；评估是否需要独立质量/风格评估 | deferred |

## 4. 非目标

- 不为“对象化全部”建表，不新增固定风格 packet 代替可探索读取。
- 不把所有风格材料都移到 on-demand：作者当前 brief 和明确约束仍是 Base。
- 不把 STYLE_RULE/AUTHOR_PREFERENCE 的存在当成完整风格对象闭环，也不把它当无价值旧方案直接删除。
- 不用文学评价或 I10 代替对象与版本验收。

## 5. 验证与恢复

- 只有真实风格编辑/版本消费者出现才启动；无消费者保持 deferred。
- 启动后须证明对象被真实编辑、召回或版本消费，而非只存在于 schema/prompt。
- 恢复时先读 23、CA02、B39 与当前 brief 边界；若现有 memory/brief 已足够，不新增对象。

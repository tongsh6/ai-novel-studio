# 42 Card System

> 状态：草案
>
> 角色：定义当前 Workbench UI 的语义卡片体系，以及它与 TurnResultViewModel、AvailableAction、BehaviorState、ProjectionHint 的映射关系。

---

## 1. 语义来源

本文所定义的所有卡片类型及字段来源严格投影于：

- `../07-workbench-ui-contract.md` §3-§8：TurnResultViewModel、`ui_cards`、`available_actions`、候选/选择/采纳边界。
- `../contracts/VS-05-ui-roundtrip-contract-pack.md` §2-§4：UI roundtrip envelope、AvailableAction 回传约束、当前冻结的 card type 最小集合。
- `../contracts/VS-04-adoption-boundary-contract-pack.md` §3-§6：候选选择、采纳边界和 projection refresh 约束。
- `../contracts/VS-03-behavior-lifecycle-contract-pack.md`：clarification / confirmation / recovery 等 author-blocking behavior 的状态来源。
- `../adr/ADR-0007-next-action-available-action-v3.md`：`primary_next_action` 与 `AvailableAction` 决策。
- `../adr/ADR-0015-turn-result-view-model-v3.md`：TurnResultViewModel 作为 UI 唯一主消费 envelope。
- `../adr/ADR-0016-projection-hint-ui-v3.md`：projection notice 的刷新提示边界。

---

## 2. 不负责范围

- 不定义卡片的最终 CSS 样式、圆角、阴影等视觉呈现。
- 绝不新增 `../contracts/VS-05-ui-roundtrip-contract-pack.md` §4 之外的 `card_type`。
- 绝不新增 `../07-workbench-ui-contract.md` §5 之外的 `action_type`。
- 不自造任何类似 `card.status` 的内部状态变量。
- 不把卡片本身当成授权来源；可提交动作只能来自同一 TurnResultViewModel 的 `available_actions`。

---

## 3. UI 场景与当前 card_type 映射

UI 场景中谈论的“确认卡”“候选卡”“恢复卡”等，必须严格映射到 VS-05 当前冻结的语义 `card_type`。

| UI 场景概念 | 当前 `card_type` | Payload / Refs 来源及用途 |
| --- | --- | --- |
| **候选方向 / 暂态产物展示** | `candidate_set` | 来源：TentativeArtifactSet / CandidateSet。用于展示候选方向、候选设定、候选片段；本身不代表采纳，也不授权写入。 |
| **澄清提示** | `clarification_prompt` | 来源：BehaviorState clarification。用于在 required input 不足时展示问题、已知信息、候选方向或自由补充入口。 |
| **执行前确认** | `confirmation_request` | 来源：BehaviorState confirmation / approval policy。用于展示确认对象、影响范围、风险和可选动作；不是采纳。 |
| **恢复提示** | `recovery_prompt` | 来源：failed recoverable decision / task state。用于展示失败原因、重试、缩小范围或继续对话动作。 |
| **解释摘要** | `trace_summary` | 来源：redacted TraceSummaryView。只展示 author-safe 解释，不暴露 raw prompt、隐藏 policy 或敏感 memory。 |
| **投影刷新提示** | `projection_notice` | 来源：ProjectionHint / reading projection status。只提示刷新或进入更新流，不能授权 UI 写入。 |
| **能力 / 策略提示** | `capability_notice` | 来源：capability registry / policy summary。只读展示系统能力、限制或当前不可用原因。 |

### 3.1 特殊场景映射约束

- **Quality Finding 场景**：以 `recovery_prompt`、`confirmation_request`、`projection_notice` 或 `trace_summary` 表达；不得新增 `quality_finding_card`。
- **Approval 场景**：以 `confirmation_request` 表达方向性确认或高风险执行前放行；不得新增 `approval_card`。
- **Projection Stale / Refresh 场景**：以 `projection_notice` 表达；不得新增 `projection_card`。
- **Tentative Artifact 场景**：以 `candidate_set` 展示，提交能力必须来自 `available_actions`；不得恢复旧 `adoption_card` 作为动作来源。

---

## 4. 卡片动作 (Actions) 约束

### 统一问答中的稿件

2026-12-15 前向约束。卡片是对话中的内容、真实产物及来源入口，不是独立采纳控制器。按 [07](../07-workbench-ui-contract.md#统一创作决策问答) 和 [41](41-workbench-layout.md#底部问答中的创作决策) 复用统一问答及共享阅读区。主 Agent 真正发问才进入问答；单稿或多稿交付不自动生成问题。原对话与档案可以回查真实原件，合法作者直接管理维持原入口。

2026-12-17 单份连续正文。只交稿不占用主输入区。是否随稿发题、日后补问或结束等待，都不改变档案权限。档案可查看原件、依据和版本关系，可从“查看原稿”引用到主对话。编辑和正式取舍沿对话办理。档案只消费服务端核准的独立操作，不接管卡内手改，也不提供独立的采用、修改后采用或舍弃。依据变化时仍可带原修改重新讨论。下文此前的共用编辑规则不再适用于这类稿件。

2026-12-20 既有章正文。交付记录和原稿标题在章名与稿号之间区分“追加到章末”和“替换整章”。同章同稿号、甚至正文相同，也可能对应不同写入范围。按实际交付的操作显示，不能合并身份。单稿确认题写明目标章和效果，手改后仍显示写入范围，题目与动作保持在正文滚动区外。见 [工作台输入区](41-workbench-layout.md#底部问答中的创作决策)。

<a id="p1-2-draft-recognition"></a>

2026-12-22 作者确认同章多稿辨认。正文交付记录、阅读标题及引用标识显示已有场景名、稿号和实际交付时间，章末追加与整章替换仍按实际操作区分。交付记录在同次作者委托、同一已定位章节有平行首稿时，可直接展示本稿与另一原件的首处不同原文片段。在真实前稿可读的修订稿上展示修订出处及本稿的不同片段。片段只辅助辨认，允许省略前后文，不是文学总结、分组依据或操作授权。不存在可对照原文时保留原有事实与阅读入口。保留原件引用，普通阅读器仍按真实修订链切换，当前问题按原题引用列稿。查看其他原稿不更改已附引用，明确引用才改变提交对象。不要求模型另起名称，不新增持久化字段、编号、候选或动作。

2026-12-17 新章与正文。仅当同一稿要新建目标章时，正文确认卡同时显示章名。点“修改后确认”才展开章名与正文，主输入保持可用。只改章名也可随主消息发出手改，选段仍按正文定位。确认只点一次，舍弃不建空章。重开原稿可以切换查看原文和手改后的章名、正文。已有章节不提供这次改名入口。见 [CP3 实测](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp3-chapter)。

2026-12-20 同组人物。逐项呈现内容和组内位置，主输入保持可用。点“修改后确认”才展开本人的编辑字段。确认后按本项回执即时刷新档案并呈现下一项，聊天回显使用手改后的姓名。继续讨论保留本项手改，停止或重开不撤销已生效项。同一句明确授权多份时按原件逐项反馈。见 [逐项事务](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-创作版本与整组事务)。

- 同一目标下保留实际版本、来源、关系和独立写法，不按名称或时间猜谱系。是否比较由实际需求决定。只读查看不自动选择；作者明确指出修改来源时绑定实际版本及范围。
- 对照取真实交付，应用核版本、计算差异并保留完整原件及前后文；模型解释文学效果，不以概括替代原字。未发编辑、阅读位置和引用相互独立，真实提交前不改变正式资产。
- 作者明确选择某稿正式写入时，只办理该稿合法效果；成功后同位置已失去执行资格的写法按真实结果转为历史参考，不再逐份催办或要求舍弃。不自动结束独立分歧。
- 采用、舍弃、修改、试读、暂缓等不再构成专属稿件操作流程；依统一问答的真实答复与应用业务效果处理。作者已明确授权不重复确认。历史可查不等于历史按钮仍然可执行。旧正文审阅实现与截图留 P1 历史证据，不代签本设计。
**作品概况与全书规划（2026-12-13）**。按 [VS-00G](../contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#全书规划在现有概况中的交付2026-12-13)，同一概况卡完整展示将写入的字段，数量明确单位，不截去靠后的规划值。概况版本已变或缺失时按服务端实际资格说明需要重议，保留原文及现有可用动作。当前作品概览只消费正式值。

卡片上的所有按钮或交互项必须来自同一 TurnResultViewModel 的 `available_actions`。UI 可以把 action 渲染在卡片附近，但不能从 `card_type`、按钮中文文案或 payload 字段推导可提交动作。

> **2026-12-19 对账：** 此旧候选卡动作条款不再作为新界面约束；当前统一创作决策见 [07 §2.5](../07-workbench-ui-contract.md#统一创作决策问答) 与 [VS-04 对账边界](../contracts/VS-04-adoption-boundary-contract-pack.md#p1-设计对账边界2026-12-19作者逐项确认方向)。服务端实际允许的动作与选项效果仍必须权威核定。

当前 UI 可提交 action_type 集合来自 `../07-workbench-ui-contract.md` §5：

- `continue_dialogue`：继续自然对话。
- `answer_clarification`：回答澄清。
- `confirm_before_execute`：确认执行。
- `cancel_behavior`：取消等待态。
- `choose_candidate`：选择候选方向或候选产物。
- `revise_candidate`：要求修改候选。
- `identify_revision_target`：指定修正目标。
- `retry_action`：重试动作。
- `narrow_scope`：缩小范围。
- `open_trace_summary`：查看解释摘要。

草稿产物另消费 `07` §4 S2 已落地的 `accept` / `discard` / `edit_then_accept`，
分别表达采纳、放弃、作者编辑该产物的正文内容后采纳。它们必须来自实际产物的 available_actions，
不得映射为创作方向的 choose_candidate。对话中的修订/放弃按 ADR-0027 D5 绑定已有对象；
修订产生独立待采纳版本，不能把“修改”解释为“修改后采纳”。

**设定采纳卡（2026-12-13）**。对话与创作决策共用[采纳边界](../contracts/VS-04-adoption-boundary-contract-pack.md)。新增稿在决定前展示 `payload.category` 对应的拟入档类别，采纳后按 `adopted_effect.type` 呈现实际结果。替换稿展示原规则版本、内容对照和沿用项。类别未定或目标已变化时，按 `discuss_candidate` 的 `discussion_reason` 说明原因，保留原稿，按已提供的动作显示重新讨论等入口。材料面板区分档案事实与章节说明，类别和范围只转换结构化字段的显示名称，不改原文。

动作的标签文案可以本地化为符合网文语境的中文（参考 `47-ui-copy-guidelines.md`），但底层的 API 调用和 `action_type` 必须遵循 Contract。

历史或口语化说法必须映射到 canonical `action_type`：

| 非 canonical 说法 | 必须改用 |
| --- | --- |
| `adopt`（口语“采纳草稿”） | 使用该产物实际提供的 `accept`；编辑正文内容后保存使用 `edit_then_accept`，均经过 adoption boundary |
| `correct` | `revise_candidate` 或 `identify_revision_target` |
| `abort` / `reject` | 取消等待行为使用 `cancel_behavior`；放弃待采纳产物使用其实际 `discard` 动作，不混淆对象 |
| `provide_info` / `answer` | `answer_clarification` |
| `resume` / `branch` | 先使用 `continue_dialogue`、`retry_action` 或 `narrow_scope`，除非当前 contract 明确新增 action |

### 4.1 NextAction 到 action_type 的最小映射

| runtime `next_action` | 允许的常见 `action_type` |
| --- | --- |
| `continue_dialogue` | `continue_dialogue`, `choose_candidate`, `revise_candidate` |
| `answer_clarification` | `answer_clarification` |
| `confirm_before_execute` | `confirm_before_execute`, `cancel_behavior` |
| `choose_candidate` | `choose_candidate`, `revise_candidate` |
| `identify_revision_target` | `identify_revision_target`, `cancel_behavior` |
| `retry_action` | `retry_action`, `narrow_scope`, `continue_dialogue` |
| `open_trace_summary` | `open_trace_summary` |
| `no_further_action` | none |

UI 不得把 `next_action`、`action_type` 和按钮中文文案混成同一个字段。

### 4.2 Clarification Card 的非表单形态

`clarification_prompt` 的底层语义是“等待用户补足系统继续推进所需的信息”，但作者可见形态不应默认是表单。

允许的内容形态：

- 缺失项说明：系统还缺什么、为什么需要。
- 已知信息：从上下文推断出的 current parameters。
- 候选方向：系统根据上下文生成的 2-3 个选项。
- 对比说明：不同选项会影响主线、人物、节奏、爽点或风险的方式。
- 自由补充入口：作者可以直接说自己的偏好。

允许的 action：

| 作者可见动作 | canonical `action_type` | 说明 |
| --- | --- | --- |
| 选择这个方向 | `answer_clarification` | 把选择作为作者补充提交给系统 |
| 换一组 | `revise_candidate` | 要求系统重新生成候选 |
| 我补充一下 | `answer_clarification` | 自由文本补充 |
| 停止当前工作 | `cancel_behavior` | 仅在服务端提供时取消当前行为，不代填作者的暂缓决定 |

禁止：

1. 因为 `required_to_execute` 就把所有 slot 机械渲染成输入框。
2. 把候选值在确认前当作已执行参数。
3. 用 UI 文案创造新的 `action_type`。

### 4.3 多候选逐项操作

当一张 `candidate_set` 同时展示多个条目时，UI 必须先检查
`available_actions[].target_ref` 的真实粒度：

- 若至少两个条目分别存在 `<candidate_set_ref>::<item_id>` 形式的独立 action
  target，卡片使用单选控件绑定“本次操作对象”；未选择时底栏操作禁用，选择后只渲染
  当前条目的 `accept` / `discard` / `edit_then_accept` 动作。
- 单选只限定本次动作目标。其他原件保留，各按自己的资格和选择决定去向。未处理不会自动列入「稍后决定」。
- 若 action target 只指向整个 candidate set，则维持整组操作，不得用前端单选制造
  “只处理一项”的假象。
- 底部统一问答骨架对应 Pencil 原型 `novel-studio.pen → 41§3-workbench-default (WBd01)`；局部控件细节以 [`48-design-system-and-tokens.md`](48-design-system-and-tokens.md) 与真实 Tauri 窗口为准。

人物原句修订沿 [VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md) 的现行动作投影。原目标版本已变化时，当前卡片角标显示「待重新讨论」，暂缓和已结束时沿用各自的状态说明。保留原裁决状态，标明原提案中的档案内容与作者原句，说明档案变化且原句保留，提供「重新讨论」。仅按后端实际动作显示，保留已提供的暂放或恢复、舍弃等选择。只读仍见说明及原文，无写入入口。不得将原对照当作现行档案。

### 4.4 具有明确修改范围的正文候选编辑

讨论区和档案显示同一稿时共用作者手改。正文变动后，编辑区继续可改，直接写入按钮换为「带着修改讨论」。说明改句随本次讨论发出、正文不会被改写。作者可取消编辑回到原件。只在对话空闲且没有未发草稿时发起新讨论，受阻时在动作旁说明当前具体原因，不要求复制粘贴，不妨碍其他合法直接裁决。

对需要重新核对作品的人物、设定提案，按实际变化说明哪些内容后来改过，不推断文学冲突。展示「重新讨论」及服务端允许时的「先修改再讨论」。作者可以边等边改。只有作者选择讨论并实际送达后，才离开编辑区。

**创作决策随作品更新。** 对已经由其他提交完整实现的作品资料、人物修订，原卡片显示“已随创作采纳”和原因。判据取自服务端的已采纳状态与实际提交引用。断线重连时也不能把这种结果当作作者刚才的采纳成功。混合方案仍待逐项核对。沿 [VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md#随创作吸收信息与结束待办) 由服务端统一给出当前事项、历史原因和操作。档案和原对话都能查到原稿及处理依据。部分内容已经写明时，只问仍需作者决定的差异。全部内容和效果已经成立时，可说明“已随创作采纳”，不能显示为作者点过采纳。只剩资料、旧说法或明确留白时，不催作者逐项结束，也不计入待选数。作者仍可主动找回原稿。

采纳重议方案后，作者可在现有成功提示旁结束对应原事项。以同作品当前原卡的 `close_candidate` 和它指向的实际已采纳稿为准，说明原稿名称、时间和原文保留。原稿仍在编辑时不催办。关闭提示或继续写作不改变原稿的关注状态，原卡上的选择仍保留。

**取舍变化后的正文底稿。** 在可继续修改的旧稿上，作者能看到“取舍已变，仍可继续改。原样采用需重新讨论。”只看旧稿不切换底稿。「以这稿继续改」切换修改对象，保留未发意见及原件。「重新讨论」沿服务端提供的动作核实采用意图。仅限审阅的对照和已经结束的历史原件不因此增加修改权限。见 [07 统一创作决策问答](../07-workbench-ui-contract.md#统一创作决策问答)。

**同一个想法的写法与旁支。** 在当前问答中按服务端确认的修订组展示。用各稿的实际文字帮助区别，显示改自哪一版。从讨论里衍生、未证实是修订的稿件独立列出，标明讨论起点。多份旧稿可以结束时，在采纳提示中提供可忽略的查看入口，沿当前采纳稿的直接来路列出旧稿，由作者勾选要收进历史的份数，默认不选。旁支、暂缓和未提交手改不自动带入。原稿可继续查阅或重新讨论。

原稿对照旁显示当前可用的「一起比较」或「单独考虑」。后续对话再次使用作者手改，只提示可对照的那份旧稿，保持单列直到作者明确决定。没有对应动作不显示控件。单独考虑后可放回去，原文和采纳选择各自保留。

同名的决策组可能在同一章并列。组名下显示组内首份可见稿件的开头，方便折叠时辨认。只在摘要里收起换行和长文，展开后各稿按原文呈现。摘要不参与分组、排序或裁决。

**创作决策中的多稿编辑（2026-12-13）**。既有档案按 [VS-04](../contracts/VS-04-adoption-boundary-contract-pack.md) 提供的修订关系分组。首次看到多稿时折叠，单份直接展示。作者在其中一份上手改时，暂缓或恢复同组另一份、收到新的修订版，都要保留仍可编辑的这份稿件及其输入，让作者能接着改。编辑值只属于原候选，确认提交时仍按它的实际动作和版本核定。

**2026-12-08 当前收敛架构实施裁决**：正文候选消费 VS-00M §6.2 的实际 `payload.mode`；`replace_segments` 的 `items` 带服务端派生的 `before`、`scene_seq`、唯一 item_id、目标引用和 replacement body。复用现 AdoptionCards 内联编辑、共享工作台/档案动作，不恢复旧 Dialog/卡片类型；每项显示实际原文和替换文本，操作范围按 mode 明示，局部项目一次原子采纳。编辑仅提交 `edited_items` 的原 item_id/body，其他三种 mode 及普通候选沿 `edited_content`；机器范围与版本不可编辑。未声明合法操作的历史候选不允许采纳，保留原文和舍弃。原始段落/换行通过正文文本呈现，内部引用不出现在作者标签。旧设计形状以下保留历史依据，不要求恢复旧模块、布局或字段。


本节适用于具有明确修改范围的正文候选：局部候选的 `modification_scope`、`scope.kind`、effect 必须一致表达 `target_segments` / `replace_segments`，每个 item 带原目标绑定；整章候选必须一致表达 `whole_chapter` / `replace_scope`，item 不得带局部目标绑定字段（包括 null 或空数组）。两者均复用已有 `edit_then_accept`、Workbench 编辑 Dialog、逐 item 正文和同一候选的 `available_actions`。范围、身份或绑定不完整时不得降级为平串编辑；无章级修改范围的其他候选仍沿原编辑合同，`prose_formatting_plan` 继续遵循文末只读预览边界。

**修订来源与动作含义。** `revision_base` / 当前卡片 `revision_of` 表达来源，不自动表示原稿仍待处理。来源为已保存章节的 `chapter:` ref，或已有 `payload.revision_target_status=ACCEPTED` 时，沿用正文候选的保存/编辑后保存动作，不提示“原稿仍保持独立待处理”。现质量角色分类统一消费绑定到当前 artifact 的来源与该状态；显式已采纳/章节来源优先排除，不因 `revise_from_findings`、质量动作或 findings 回落重新判为原稿/修订稿。相反，待处理候选再次修订仍可保留章范围并使用真实原 artifact 来源，不能按 scope 有无排除。冲突来源不推测优先级，无关卡片不得影响当前目标；不增加新角色、状态、动作或 ID 解析平台。

1. **一份候选，一次保存**。一个正文 candidate set 的多个 item 组成同一份候选：局部候选分别绑定修改区域，整章候选按既定顺序组成新正文；两者均按 set 原子采纳。不能套用 §4.3 的单选方案，不能给每个 item 另造采纳按钮。卡片与作品档案入口必须打开同一目标、同一动作的编辑 Dialog。
2. **分项编辑正文**。弹窗沿当前候选的已验证 item 顺序纵向呈现每项只读标题与正文输入框。结构标签使用“修改内容 1”“修改内容 2”等，不把存储片段数称为文学段落数；标题与正文仍取原候选。所有项共享一个“保存修改后的版本”主操作和一个“取消”操作，不提供新增、删除、重排区域或修改目标范围的控件。
3. **说明操作范围**。局部候选说明各项一起采纳，未列出的正文保持原样；整章候选说明各项按原顺序组成完整正文并替换整章，不得误用“未列出的正文保持原样”。标题沿用“修改后保存”。文案仍集中于现有 copy owner，不在组件里复制另一套业务说明。
   **AC01（2026-11-28 作者确认）**：普通保存也须在动作前直接展示实际写入效果，不依赖鼠标悬停或第二次确认来解释本来已知的效果。局部/整章仅依据当前候选一致的 `modification_scope`、`scope.kind` 与 `adoption_effect.mode`；真实 append 说明追加不替换，已采纳设定修订依据 `revision_target_status`、`revision_of`、`supersedes_ref` 说明替代旧版且保留历史。卡片、底栏、现有档案待采纳入口和编辑弹窗复用同一效果说明；正文仍只在工作台候选卡采纳，不因此扩展档案能力。不从标题、作者文字或无绑定的候选猜效果，不把机器 ID 展示给作者。充分披露并明确保存是作者对该效果的授权，不免除后端范围、版本、冲突、真实未告知风险的 gate；AC01 后续仅对 Q1c 已证明的 memory-backed 真实替代取消重复确认：须从现 resolved adoption 精确绑定旧设定、实际 memory 与类型/状态，展示旧内容、新内容及历史保留说明；来源不可读或不匹配时不授予保存。服务端独立核对当前有效事实，过期拒绝，必要风险确认仍保留；见 VS04 AC01。
4. **机器绑定不成为作者文本**。目标 segment IDs、版本、哈希和 item IDs 仅承担内部绑定；不进入可见标签、title、ARIA 描述或输入框。输入框关联可访问的“修改内容 n”及原 item 标题。作者正文中合法出现相同术语时保持原文，不按关键词清洗。
5. **只回传作者改动的正文**。既有 `AuthorActionInput.payload` 承载 `edited_items: [{item_id, body}]`，并保留实际 action/source/target 身份。服务端从原 pending 候选绑定每个唯一 item ID，保留原目标集合、scope、effect、基准版本、哈希和来源。未知、重复、遗漏的 item ID 或客户端注入的目标改动都不能成为采纳授权；本分支不同时发送 `edited_content`，也不由平串正文反推区域。
6. **正文值保持完整**。未编辑项保持原始 body；已编辑项使用正文输入框变更事件提供的完整值。不得 trim、拼接空行、按段落重切或把多个 item 合成一个值。空白检查只决定是否允许提交，不重写正文；任一项为空或只含空白时禁用整组提交，不把它解释为删除区域。
7. **复用现有编辑状态**。扩展当前 `editDialog` 的内容形状，以明确模式区分原平串编辑与局部/整章正文共同使用的 item 列表；不新增平行编辑 store、持久草稿缓存或每 item 的 useState。目标、原候选快照、所有编辑值和 submitting/failed 归同一 Dialog 状态，退役独立的重复提交状态。生命周期与迟到结果约束见 `46` §6.1。
8. **完整可达**。沿用现有 Dialog、textarea、按钮与主题样式；弹窗高度受视口约束，正文列表可滚动，标题、失败提示和统一操作区可达。焦点顺序按正文项顺序，不能因项数增加把保存按钮移到不可达的视口外。

核心空间位置对应 `novel-studio.pen` 的 `41§3-workbench-default (WBd01)`（底部操控坞统一问答与材料区）；历史 `PZAVY` / `IIPsi` / `AH4WW` / `ksNvT` 局部候选画板已随核心骨架收敛退役，实际交互与视觉交付以当前真实 Tauri 桌面窗口为准。

---

## 5. 验收标准约束

1. 每类卡片都已说明对应的 contract 来源。
2. 绝对没有新增 VS-05 §4 之外的 card type，或 `07-workbench-ui-contract.md` §5 之外的 action type。
3. 卡片状态（如是否完成、是否挂起）必须从 TurnResult、task state、artifact state、adoption state 或 projection state 中读取，不得自造 `card.status`。
4. UI 无法映射的场景，必须先修改当前设计 contract / ADR，不允许在组件里临时命名。


## 分段方案的预览（B90 现行实现，承接 ADR-0029）

S3c 沿用 §3 candidate_set 与现有正文候选卡布局。`artifact_type=prose_fragment`、`payload.mode=format_only` 时，明确显示“只调整排版，不改动字句”，展示只读的“排版预览（应用生成）”及完整 `formatting_preview`。模型提交换行位置计划而非正文；应用生成预览不冒充模型原文。本模式是 §4.4 正文编辑的例外，仅消费服务端提供的采纳、舍弃动作，不提供编辑后采纳；需改变方案时重新对话提出计划。旧 `prose_formatting_plan` 独立类型不恢复，不新增卡型、状态、隐藏标记或验收入口。文案集中于 copy.ts，实际原生显示与交互仍待可达环境验收。

## 正文、人物与设定候选的实际材料依据（VS-00G）

**候选辨识（P1 真实续接）**：同一候选卡在工作台及档案展示来源记录的实际交付时间（本地时间，区别于模型开始生成及作者采纳时间）。若存在服务端同作品 `revision_source`，展示真实来源稿名称与交付时间；来源不可回查时说明，不展示内部 ref 或依据先后顺序假造修订链。独立同名候选保留各自时间与裁决入口，不默认最新即作者所指。继续使用现有辅助文字样式与共享卡片，无新卡型或版本管理状态。

工作台与档案待采纳区域复用 `AdoptionCards`。候选有实际 `material_basis` 时展示材料项数，按需「查看实际依据」读取同作品、同候选保存的原始观察及其覆盖，先展示各记录的章名、取材时间与读取范围，原文和取材时的章节说明分别按需展开，默认均收起，不以当前内容替代历史版本；修订稿可以沿用前稿依据，同一章的多条记录各自显示原工具消息的记录时间。明确说明材料供应不等于提炼正确，作者编辑后的内容也不是原依据的逐字引述。显式空材料表示合法自由构想或作者主动设定，真实原文登记另行标明；历史缺失不伪造来源。无法回查时诚实提示。回查仅为只读展示，任何采纳仍由 `available_actions` 和原裁决事务授权、复核。当前不为外部资料新增卡型。

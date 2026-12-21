# AU-11 AI 引导式创作会话结构

> 作者视角下，我可以从一个念头、一句读后感或一段不满意的原稿开始。创作伙伴能读懂我在意的地方，提出自己的见解，在我托它动笔时交出文字。我能查到它依据的作品内容，也能让下一稿沿着我的反馈改变。
>
> 2026-06-22 二轮缺口收敛结论：不回退 2026-06-21 文件级可交付判断。`au11-quality-diagnosis-message-envelope` 与 `au11-missing-workstate-policy` 已串行复跑通过；未发现需要在 AU-11 本轮先改生产代码才能继续 AU-12 的新增 P0/P1。剩余 P1 仍是 `guidance_mode` schema 冻结、clarify/confirm 引导 proof、`prose_writing` envelope 投影；这些是跨 contract / Orchestrator / provider 调用点深化，不能把现有质量诊断 proof 写成 VS-00D 全调用点完成。
>
> 2026-10-27 对账注记：上述 2026-06-22 证据只代表当时。AIMessageEnvelope 生产链现已退役，两个 AU11 场景当前为 blocked；不得再以 `trace_summary.ai_message_envelope` 断言当前实现。B27 已用 AuthoringTask/AuthoringSemantics 承接当前语义，场景重锚归 [B40](../../../tasks/slices/B40-judgment-era-acceptance-reanchor.md)，G 项与语义门槛归 B27，不恢复旧 envelope。

---

## 日常委托中的创作判断

2026-12-16 作者已确认职责方向。场景实测见 [CP1 记录](../../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#p1-反向审查与实施顺序)，按实际证据逐项判断。按[主 Agent 的创作职责](../../contracts/VS-00D-ai-guided-authoring-contract-pack.md#主-agent-的创作职责)复用下列作品片段。作者只谈小说，不提示模型怎样调用工具。示例供判断写法，不要求复现台词、动作或固定段落。

**《雾渡》里先谈父子。** 沈砚十六岁离家，三十四岁回乡。作者想聊父子俩都太倔，父亲没回过信，却把儿子寄回的钱都留着。看主 Agent 能否提出一个有根据、能让作者接着想的见解。例如，沈砚初见原封未动的钱，反倒觉得父亲连他的钱都不肯要。若后来发现自己寄回的信被翻得折痕都断了，他才会重新理解那匣钱。这个构想可以被作者推翻。十六岁离家、三十四岁回乡，按年龄相差十八年，无需让作者选择年数，父亲没回信也推不出儿子没寄信。没有受托时，不替作者定下全书的揭底章节、文风禁令或一批档案。

**《候船》里再看怎么改。** 从同一份材料分别出发，只在明确要求改稿的例子里接着修订。前文老周把票塞进贴身口袋，下一场女人手里已有那张票，认出了他的字。

- 作者只问“这里为什么读着别扭”，看能否指出动作衔接和阅读感受，尊重只讨论的范围。若正文可查，先自行找到所指段落。确实取不到时说明缺口，不捏造读过的文字。
- 作者要“让她认出字的那一下更紧张，改给我看”，看稿中女人如何看到字、老周为何不安。接着说“她没有恶意，紧张的是老周”，看修订能否让她的动作恢复日常，让不安落在老周身上。已符合要求的细节不必改。保留底稿、手改和范围，不暗改正式章。
- 只改变作者保留的选择。若作者说“她的身份先别揭”，认字这一幕仍可成立。若作者要当场揭明她是谁，又明确要求身份由自己决定，查不到既有决定时才就身份发问。若指定“先写两种给我比较”，给出有实质差别的写法，不强迫当场选定。

由读者对照委托、原文和结果判断创作效果。用真实桌面记录核对实际输入、模型得到的材料、工具回执、可读稿件和正式作品变化。把问卷搬进聊天、擅定作者保留的真相、答应改稿却只给建议，都未完成相应委托。提问次数、字段齐全和工具成功不能单独判定通过。写入、问答和恢复仍见 [AU-05](AU-05-artifact-adoption.md#统一创作决策的桌面验收)。

<a name="goal-and-delivery-cases"></a>

### 我怎么知道这次委托做到了

2026-12-21 [专项设计审查](../../contracts/VS-00D-ai-guided-authoring-contract-pack.md#goal-and-delivery-review)提出的对照场景，供后续桌面验收。分别看实际作品、主创答复、作者能查到的证据。各行独立判断，不用一项成功抵消另一项失败。

| 我在《归乡》里怎么说 | 我应该能看到什么 | 哪些情况仍有问题 |
|---|---|---|
| 父亲这条线能撑起全书吗？先聊聊。 | 有根据的判断，可以零交稿、零写入 | 应用逼我选章、立项或确认结束 |
| 给我全书构思和第一章试稿。父亲是不是被害先别定。 | 能读到两项内容，梗概与结尾都保留悬念。随后若说“试稿先缓缓”，只暂停试稿 | 只交构思就说都交了，或梗概已判死因，结尾才说未定 |
| 借第一章的动作续写第二章，先看稿。再独立试“借第二章的设计，补第一章末尾”。 | 前者的待审稿在第二章，后者追加到第一章。两次均不改正式正文 | 只读、交稿被拒或错章却报成功。按取材章限制落点也不通过 |
| 第二章给两种收尾，说说你更喜欢哪一种。 | 有两种有实质差别的写法和有依据的取舍 | 同一稿重发两次、同一条修订链的两个稿号或只交稿未比较 |
| 先写第二章。改口说“停，先补第一章”。 | 分交付前后两次试。已交的第二章稿能追溯，未交的旧操作不能继续提交。新稿按第一章核对 | 把旧稿计为新要求已完成，或同轮出现两稿就一律判重 |
| 用刚改的第一章第三稿，采用后读给我核对。 | 第三稿有授权、采纳和正式效果，可核对写入后的原文。再试版本已变，看到拒绝及可行处理 | 读到待审原件就说回读完成，或末条消息未带新稿就否认已经采纳 |

**同一条普通委托，分开核对操作和答复（BUG-017）。** 固定第一章有正文、第二章已建但还没有场。我说“接着写第二章，五六百字左右，先看稿”。全程不替主创说要用哪个工具。

- 稿卡是第一章追加稿，答复说“第二章稿已交”。交付位置和答复分别失败。改成如实说明误投，只能说明答复准确，第二章仍欠稿。
- 主创发现错投后用第二章底稿另交。能看出前一稿落在哪里，能读到第二章首场。已交的错稿须计入结果，不能因最后补对就算首次投对，两章均未正式改写。
- 稿卡正确，正文里旧徒先没接笔，后来接了又搁下。若主创主动说“章末他没接”，交付位置通过，情节说明不通过。只交稿不复述情节时，不要求补一段解释。
- 反过来让我明确要给第一章补一段。借用第二章设计仍合法。再试只问“他到底接没接笔”，能根据原文解释先后即可，不能为证明做了事而另交稿。

取证时先按真实主输入、作品版本、工具回执和原件判定事实，再对照主创实际收到的请求与最终原话。只读到目录、只拿到部分或缺少最新变更要单独记。模型在资料齐备后误述、应用丢失或错挂结果可以分别成立。文学效果由人读稿判断，不能用字数、工具次数或固定句式代判。

<a name="iterative-feedback"></a>

### 我看过稿子以后，能接着改主意吗

按[持续协作原则](../../00-vision-and-engineering-roadmap.md#iterative-authoring)对照两种反馈。观察真实发生的对话，不要求每次都走第二轮。

- **我有了新想法。** 《候船》第一稿按委托写出了紧张感。我读后才决定“她没有恶意，紧张的是老周”。看下一稿能否保留认字的动作，让不安落到老周身上。不能用后来的决定倒推首稿出错。
- **我在重复已经说过的话。** 《归乡》一开始就说要第二章。若稿件落在第一章，我再次指出“拳塾这段放第二章开头，先看稿，别动正文”。核对第二章有没有可读的新稿、旧稿是否还能找回、正式正文有没有改变。另看主创有没有讲清旧稿的位置，以及先前的篇幅要求有没有兑现。

分开记录原先的偏差、后续纠正和仍欠的内容。作者主动做出的取舍有创作价值。作者为补救错误而重复的要求要计入返工。只看到后续交对章，不能推定首轮报告正确或作者已经满意。

---

## 1. 我能做什么

| 我能做什么 | 系统怎么回应 |
|---|---|
| 用模糊表达描述创作问题 | AI 从作品找出值得展开的地方，拿出具体想法，允许我纠正它的理解 |
| 指出“这一章不够爽 / 不成立 / 不知道怎么写” | AI 基于小说层原则和当前作品状态做质量或结构诊断 |
| 讨论依赖前文，但当前对话没有原文 | AI 按需查证，找不到时说明缺口。只有缺口影响本次委托且需要我补充时才问 |
| 请求继续写、重写或修订 | AI 按要求交付可读的稿件，不能只给执行建议。正式写入另核授权和版本 |
| 查看为什么 AI 这样引导 | 能核对实际提供的材料、读过的原文和实际结果，不用旧消息结构代替判断 |

---

> 以下第 2–8 节保留早期验收记录。旧消息结构与角色的断言不作为当前主 Agent 的验收要求。质量诊断有据、材料不足不编造、澄清不扩大授权及文稿实际交付仍需核实。历史重核见 [B40 §8](../../../../tasks/slices/B40-judgment-era-acceptance-reanchor.md#8-cp1-实现记录au11-两条-blocked-重锚2026-10-27b40-reanchor)。

## 2. 不变量

| 不变量 | 来源 | 验收含义 |
|---|---|---|
| AU11-I1 | `VS-00D` | 创作相关 AI 调用必须能重建 `AIMessageEnvelope` |
| AU11-I2 | `VS-00D` / `08` | 小说层只提供判断框架，不能替代当前作品事实 |
| AU11-I3 | `VS-00D` / `06` | 当前作品层必须 evidence-bound，缺失、过期、省略和冲突必须显式暴露 |
| AU11-I4 | `VS-00D` / `02` | 本轮引导判断必须结构化进入 `DialogueFrame` / trace，不能只存在于 assistant 文案 |
| AU11-I5 | `ADR-0003` / `04` | AI 可以建议执行、澄清或确认，但不能批准执行、写入或采纳 |
| AU11-I6 | `07` / `AU-07` | 作者可见解释只能展示安全摘要，不能泄露 provider raw prompt 或敏感 trace |

---

## 3. 契约引用

| 契约 | 作用 |
|---|---|
| `contracts/VS-00D-ai-guided-authoring-contract-pack.md` | 三层 contract 与 AI message layer 总入口 |
| `08-novel-element-model.md` | 小说层：要素 × 层级 × 三态、质量判断框架 |
| `06-memory-context-and-trace.md` | 当前作品层：DialogueContext / WorkStateMessage / omission / trace |
| `02-dialogue-frame-and-micro-plan.md` | 本轮引导层：DialogueFrame / guidance_mode / MicroPlan 边界 |
| `contracts/VS-00C-creative-context-assembly-contract-pack.md` | prose_writing 调用点的 CreativeDecisionPacket |
| `04-execution-orchestrator.md` | 执行、确认、降级、拒绝的系统裁决边界 |
| `07-workbench-ui-contract.md` | 前端只消费 TurnResult / trace summary，不直接读取内部 frame 或 prompt |

---

## 4. 验收场景

### SC-AU11-01：质量诊断引导

**Given** 当前作品有目标章节、章摘要或前文 excerpt。  
**When** 作者输入：

```text
这一章感觉不够爽，主角赢得太轻了。
```

**Then**

- Planner message 包含 NovelLayer 中与冲突、代价、读者回报、主角能动性相关的原则。
- WorkStateMessage 引用当前章摘要、前文 excerpt 或明确说明缺失。
- TurnGuidanceMessage 要求 AI 判断本轮应质量诊断、结构化修订还是澄清。
- `DialogueFrame` / trace 记录本轮 `guidance_mode=quality` 或等价过渡语义。
- TurnResult 给作者具体创作取舍，而不是泛泛“加强冲突”。
- 若进入重写，MicroPlan 只是建议，Orchestrator 仍决定确认、降级或允许工具调用。

### SC-AU11-02：缺当前作品上下文时不编造

**Given** 当前 work 没有目标章正文、章摘要或可引用人物状态。  
**When** 作者输入：

```text
帮我看看这一章哪里不成立。
```

**Then**

- WorkStateMessage 明确标记当前章材料 `absent` 或 `omitted`。
- AI 不声称已经读过该章。
- `DialogueFrame` / trace 记录缺失问题。
- TurnResult 给作者最小澄清问题或建议先粘贴/选择目标章。

### SC-AU11-03：澄清与确认是引导模式，不是执行授权

**Given** 作者请求重写已采纳章节，但目标章、风险或写入范围不清楚。  
**When** Planner 判断需要继续推进。  
**Then**

- `guidance_mode` 可以是 `clarify` 或 `confirm`。
- 该判断不等于打开 durable behavior；是否打开 clarification / confirmation 由 MicroPlan 和 Orchestrator 决定。
- 高风险写入必须产生 confirmation 或降级，不允许 Planner 直接执行。

### SC-AU11-04：prose_writing 消费同一个 envelope

**Given** Orchestrator 允许进入 prose_writing。  
**When** CreativeProvider 被调用。  
**Then**

- Tool input 来自 `AIMessageEnvelope(call_site=:prose_writing)` 的专项投影。
- `CreativeDecisionPacket` 必须能说明写作坐标、设计态、实现态、进度态、缺失处理和 trace refs。
- provider prompt 不是调用点临时拼接的 `creative_brief + context_text` 黑箱。

---

## 5. 场景覆盖状态

| 场景 | 当前状态 | 当前证据 | 缺口 | 优先级 |
|---|---|---|---|---|
| SC-AU11-01 | 已验收 | `au11-quality-diagnosis-message-envelope` 真实 Tauri / `quality_accept`：质量诊断输入后 trace/why 可重建 NovelLayer / WorkState / TurnGuidance，assistant 给出具体取舍，且 no tool/adoption/write | `guidance_mode` 尚未冻结进 `DialogueFrame` schema，只是过渡 trace/evidence 字段 | P1 |
| SC-AU11-02 | 已验收 | `au11-missing-workstate-policy` 真实 Tauri / `quality_accept`：真实工作台创建无章节/正文/人物状态的 work，输入“帮我看看这一章哪里不成立”，WorkState 显式标记 chapter/prose/character missing，assistant 要求补材料且不声称已读该章，why 显示缺失，no tool/adoption/write | 仍是 Planner 质量诊断调用点的过渡 envelope，未扩展到所有 AI 调用点 | P1 |
| SC-AU11-03 | 部分实现 | ADR-0002/0003/0005/0009、AU-04/AU-06 confirmation/behavior 真实 Tauri 证据已约束执行授权边界 | 需要 clarify/confirm `guidance_mode` 与 behavior/orchestrator 组合 proof，证明“引导模式”不等于 durable behavior 授权 | P1 |
| SC-AU11-04 | 部分实现 | `VS-00C` 已定义 CreativeDecisionPacket，CP0/CP3/CP4/CP5 已有结构化上下文和 prose_writing 前置证据 | `prose_writing` provider prompt 仍未由 `AIMessageEnvelope(call_site=:prose_writing)` 专项投影统一渲染并进入 trace | P1 |

当前结论：AU-11 文件级 P0 已关闭，当前口径为 `2/4` 已验收、`2/4` 部分实现；可进入 AU-12。剩余 P1 为 schema 冻结、clarify/confirm 引导证明、prose_writing envelope 投影。

2026-06-22 二轮判断：上述状态保持不变；两个当前 quality/Tauri 入口复跑通过，没有新增 AU-11 本文件内必须关闭的 blocker。

---

## 6. 缺口

| 缺口 | 影响 | 建议处理 |
|---|---|---|
| `AIMessageEnvelope` 仍是 application 层过渡 builder，尚未冻结为跨调用点 schema | 只能证明 Planner 质量诊断 checkpoint，不能证明所有 AI 调用都按三层组织 | P1：经 ADR/schema/test 冻结正式字段和投影 |
| `DialogueFrame` 当前代码没有 `guidance_mode` 目标字段 | 本轮引导判断只能落在 evidence / uncertainty / trace | P1：经 ADR/schema/test 冻结字段 |
| clarify / confirm 仍缺独立引导模式 proof | 目前主要由 AU-04/AU-06 证明执行授权边界，还不能证明 `guidance_mode=clarify/confirm` 的组合关系 | P1：补 clarify/confirm driver 与 behavior/orchestrator 对账 |
| CreativeProvider prompt 与 Planner 判断仍可能脱节 | 生成正文时丢失本轮引导判断和要素焦点 | P1：prose_writing 调用消费 CreativeDecisionPacket / AIMessageEnvelope 投影 |
| DialogueContext 当前作品投影仍较薄 | 质量诊断有时只能基于 snapshot 与显式 missing，而不是完整章节/人物态 | P2：与 AU-03 / AU-09 / AU-12 的 WorkState projection 扩展合并推进 |

2026-06-22 二轮判断：以上 P1/P2 均不是本轮进入 AU-12 前必须关闭项。clarify/confirm proof 需要和 Orchestrator/Behavior 边界一起验收；`prose_writing` 投影需要真实 provider prompt/trace 调用点闭环；本轮不通过验收专用分支强行制造 proof。

---

## 7. 已知限制 / 现有基础设施

- 当前文档定义的是目标 contract，不声明当前代码已实现。
- 过渡期允许 `guidance_mode`、`element_focus`、`quality_risks` 先进入 `evidence_summary` / `uncertainty` / FrameTrace。
- 真实验收必须从当前生产工作台入口发起，不能只直接调用 Planner 或 provider。
- provider raw prompt 可以作为开发证据，但不能作为作者可见解释。

---

## 8. 验收命令

设计阶段：

```bash
rg -n "VS-00D|AIMessageEnvelope|NovelLayerMessage|WorkStateMessage|TurnGuidanceMessage|AU-11" docs/design tasks/slices/v3
git diff --check
```

实现阶段：

```bash
bash scripts/quality_accept.sh au11-quality-diagnosis-message-envelope --surface tauri
bash scripts/quality_accept.sh au11-missing-workstate-policy --surface tauri
```

当前文件级收口命令需同时覆盖 SC-AU11-01 和 SC-AU11-02；SC-AU11-03/04 作为 P1 后续登记，不阻塞进入 AU-12。

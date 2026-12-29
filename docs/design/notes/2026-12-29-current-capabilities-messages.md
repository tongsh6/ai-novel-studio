# 第五维 · 当前实际可用能力的模型可见原文

2026-12-29 · **作者确认第五维「当前实际可用能力」的动态上下文整体定稿。** 沿[方案 C 的 36 项分工与六项维护原则](2026-12-29-current-capabilities-context.md#principles)，确认动态声明、参数及可选项、条件提示、反馈与场景变化。单项工具维持 [VS-00M §16–23 定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1184)。场景中的工具数量和引用是示例。尚未按本版切换运行时或完成验收。 本文 T01–T63 保留原 63 项已定稿声明的样例。随后确认的[第五组自检结果提交](2026-12-29-pre-delivery-self-review.md#review-options)使主创职责增至 64 项。最小输入及[依据原则](2026-12-29-pre-delivery-self-review.md#review-refs)已定。[主创自检的声明、选项和回执](2026-12-29-pre-delivery-self-review.md#review-instructions)另列定稿，不计入下文原样例。 T40 及原场景中 17 的交付成功示例只说明实际交付后的效果。对照[已定的 17 号新声明、唯一回执和后续应用事实](2026-12-28-prose-and-structure-tools.md#write-new-prose-handoff)，不得把已交付结果提前用于待检阶段。T41 的原场景与[18A 定稿指令](2026-12-28-prose-and-structure-tools.md#append-prose-handoff)同样区分待交准备与实际交付。T42 与[18B 定稿指令](2026-12-28-prose-and-structure-tools.md#revise-prose-handoff)对照，选区外不得扩改。T43 的旧回执只示意实际交付成立后的效果，对照[18C 定稿指令](2026-12-28-prose-and-structure-tools.md#rewrite-prose-handoff)。T44 交付示例与[18D 定稿指令](2026-12-28-prose-and-structure-tools.md#format-prose-handoff)对照，准备预览不代表已交付。 T40 和 T43 另见[首次新稿整体自修](2026-12-28-prose-and-structure-tools.md#new-prose-rewrite)，权限和专用声明均已定稿。 T05 和 T45 沿原独立场景。03C 和 19 联合决定已确认方案 C，[协作时的动态声明与结果](2026-12-29-authoring-interaction-review.md#outline-structure-words)已整体定稿。

[已有设计](#design) · [现役与实发](#actual) · [发送分工](#proposal) · [附加提示原文](#hints) · [28 次场景对照](#scenes) · [63 项声明与回执](#catalog) · [共同查阅条件](#common) · [验证与原任务](#proof)

**作者说“沿我改过的乙稿，只动圈住的一句”。** 主创先去读甲稿，再查第三章。此时能改变的是创作依据。修改目标仍是乙稿的选区。等作者答题回来，能沿原句改就直接改，缺这一次的原文依据就告诉主创去哪里补。手里恰好有第三章全文，不能据此获得改写第三章的委托。

<a id="design"></a>

## 一、已有设计

| 已定依据 | 对这份原文的约束 |
|---|---|
| [全书导航](../00-vision-and-engineering-roadmap.md#whole-book-navigation)和[主创系统级指令](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#L239-L290) | 主创自主判断文学需要，能够直接回应、查证、创作或提建议。操作可用不要求调用。要作者亲选才停相关部分，作者改向后尊重新方向。 |
| [四层责任](../contracts/VS-00D-ai-guided-authoring-contract-pack.md#L211-L218)和[四项工具原则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1161-L1184) | Application 在真实作品、会话、运行和提交范围内提供能力。各工具承担一种主要业务结果。按本次选择收窄参数，尽量避免猜号、重复输入和选错对象。 |
| [第一维](2026-12-29-work-direction-context.md#changes)、[第二维](2026-12-29-author-request-messages.md#change)、[第三维](2026-12-29-effective-author-decisions-messages.md#changes)、[第四维](2026-12-29-current-manuscript-messages.md#changes) | 方向、委托、已定与未定、稿件版本在各自原位置保留。第五维用同一批事实说明本次哪些动作和参数成立，不再抄原文。 |
| [方案 C](2026-12-29-current-capabilities-context.md#options)、[分工](2026-12-29-current-capabilities-context.md#items)、[更新](2026-12-29-current-capabilities-context.md#lifecycle) | 动作随声明，缺口随相关材料，结果随回执。没有常驻能力总表或额外能力查询工具。身份、授权、并发、事务和原文完整性仍在执行边界复核。 |
| [Hook](../domain/25-maintenance-hooks.md#L114-L125)和[交前自检](2026-12-29-pre-delivery-self-review.md#execution-choice) | 写前、读后、交稿与正式写入后按实际结果刷新。交前检查针对作者实际将读到的同版章稿。示例里的成功交稿假设相应检查已满足。本文不替自检结果形状、停改策略或新增执行器作决定。 |

<a id="actual"></a>

## 二、当前实现与真实发送

本机主检出 `e24314b7`。沿[已核历史样本](2026-12-29-current-capabilities-context.md#observed)复查本机 12 月 26 日第 37 行至 28 日第 308 行的同书请求。主创 1,678 次、后台 93 次。应用按[入口和角色](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L971-L990)、[问答限制](../../../apps/novel_application/lib/novel_application/later_question.ex#L19-L65)、[真实窗口内的材料和工具](../../../apps/novel_application/lib/novel_application/session_history.ex#L131-L230)组织声明。执行时沿[实际请求和当前状态](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L1244-L1307)与[形状校验和反馈](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L353-L438)处理。

**本机历史的对照范围。** 本次核对包括《北归》连续 11 次主创请求、另 4 次主创请求和两次后台请求各自的完整原生工具数组、实际可选参数和 `tool_choice`。相关前序调用和回执按原生调用号配对。仅选第五维相关内容，私有稿件、真实技术引用和历史请求包不抄入仓库。28-305/10 表示 12 月 28 日日志第 305 行的消息下标 10。

| 真实位置 | 看到的变化 | 设计要防止的误判 |
|---|---|---|
| 28-298、299 | 18 项声明，正文只列 `create`。查到稿件，但按正式章号查找未命中 | 查到交付记录不证明读过原件。正式章不存在仍可有待采用稿 |
| 28-300、301 | 名称仍为同一组 18 项。读《北归》后有 4 种正文模式，另读第 87 章后有 7 种 | 不允许将参考章的可改范围借给未采用稿 |
| 28-302 至 304 | 发题缺来源，补查暂缓后按新题登记。下一次才有等待工具 | 模型不应先试错才能发现缺少哪份实际依据 |
| 28-305 至 307 | 原稿仍在消息中，答后可用正文模式只余 `create`。取舍参数出错后修正，正文可选材料由 1 项变为 2 项 | 旧稿可见、可作取材、可改本稿和正式授权要分别核。不能用起稿代替指定版本修订 |
| 28-308 | /31 是交稿，/34 才是同一稿件的采用效果 | 不把已交、提问、采用、正式回读合成一种成功 |
| 27-436、437、439、440 | 处置问题后转成只读，后续只有六个读口。再提交正文被拒 | “先改稿”不应被主创误处理为“结束确认只讨论”。真的转成只读后则遵守实际边界 |
| 27-345、637 | 后台只收到 `submit_review`，分别只接章页的 `passages` 或整理小传的 `summary` | 后台没有主创写权。工具名相同也要按当次字段返回 |

现役第 100 章 28-302/14 的条件反馈原文如下。这是当时的合并入口。迁移后执行对应的 20、23A 定稿，不同时提示新旧读法。

```text
本书有暂缓问题。先查 read_archive(facet=later) 再问，属于原问题时带它的 later_ref，确实无关的新问题填 new。不要把同一件事重复交给作者。
```

27-440/60 的只读拒绝原文如下。

```text
本次只可查阅或在对话中回应，请按当前用途完成，不要交稿或登记。
```

<a id="proposal"></a>

## 三、实际发送方式（定稿）

**通常没有单独的第五维消息。** 一个判断最多需要看下面三处相关信息。模型响应中的实际调用另列，方便核对入参与回执，不把示例答案预先发给主创。

| 发送位置 | 完整内容在哪里 | 何时更新 |
|---|---|---|
| 当次请求的 `tools` | 业务名称、已定四段说明、当前条件句、`parameters` 中的必填、互斥、对象、限定范围、可选引用与组合 | 每次请求在取得实际可见材料后按当前资格生成。同一份稿的不同手改、不同稿的同名段落各自核准 |
| 相关应用消息 | **仅在其他位置未说明且会影响下一步时**才附[本次操作范围](#hints)。原件与作者发言不改角色，不伪装成系统指令或工具返回 | 变更、只读、缺口出现时补足。新结果已解释就不重复，过期的条件不能在下一次判断中继续生效 |
| 后继请求中的工具结果 | 七个外层字段和实际 `data`。原生调用号配对，读取覆盖、来源、实际效果、失败和恢复各自说明 | 实际调用提交后才有。知道有后续不能提前编造下一页、答案、版本或正式写入。等待或结束时不为展示回执另起请求 |

**阅读约定。** 以下用当前历史样本所用的 Chat 形式展示。工具名、描述与参数位于 `tools[].function`，示例中 `tool_choice` 为 `auto`。项目里的 `input_schema` 在这种投影中对应 `parameters`。其他协议沿同一 RequestIR 保留业务含义，不能由本例推定已真实验证。结构化的实参和结果正文为便于阅读按 JSON 解码展示。回程按真实协议分别承载调用和 `role=tool` 的内容，不把完整说明、调用和结果提前拼成一段提示。

**关于完整范围。** 每项示例的资格是给定的业务前提。下文用共同查阅条件和每一步另列的声明明确构造本例的能力集合。实际产品须依据当次真正获准、可投影的全部能力生成。不能按作者话里的词挑工具、把样例当固定白名单或限制每轮工具数量。没有开放的未来能力不得提前宣布。已有充分依据就能直接答复，禁用写入不等于禁用阅读和讨论。

### 3.1 不要让主创猜的四种变化

1. **已有一项合法操作。** 对象已经唯一绑定且对应工具允许免选，就省略选择字段。仅有一个可选目标而尚未绑定时，仍由主创按原话选择。
2. **有多份合法原件。** 标签和参数指向同一组原件。用实际合法分支限制对象与版本的组合，不能把甲的手改引用用于乙。看 04b 的 D2 与 V2H，以及 05 的严格选段。
3. **暂时缺依据。** 优先在能补齐它的原件、工具或上一次反馈中说明。没有可办原件时不空挂写工具。跨工具的实际缺口仍不清楚时才补一句。没有合法查法就如实说明，不让主创循环重试。
4. **实际结果变化。** 等答、补充、交稿、正式处置和换书后重新核准。原生工具数组反映新结果，不发“新增几个、删除几个”的技术变更日志。只有旧资格可能继续误导且当前原因未说明时才提示影响。成功的已办项不再重复提交。

<a id="hints"></a>

## 四、能力变化提示全文

按定稿使用的可选标题为“【应用数据 · 本次操作范围】”。只有下列场景里的正文确实没有由其他位置说明时才需要它。每个代码块都是一次独立的完整内容。没有命中就不发。标题、引导和工具名均不能生成授权。

**04a　先找两份同名稿**

```text
【应用数据 · 本次操作范围】
查交付原件可先用 search_deliveries 定位。本次尚无可直接读取的原件引用。
```

**08a　新题发出之前缺暂缓依据**

```text
【应用数据 · 本次操作范围】
本书有稍后决定。发新题或重提前，先查作者取舍中的暂缓事项。
查阅暂缓　read_author_decisions({"view":"later"})
```

**09a　答题后需恢复原选段**

```text
【应用数据 · 本次操作范围】
本次修订仍指向《船票》乙稿手改版。当前没有完整的选区原字。可用 read_delivery 读取这份稿的 selection。
```

**10a　等待确认时作者要求改稿**

```text
【应用数据 · 本次操作范围】
本次不能直接结束该确认。改稿沿所指版本办理，已有明确决定按实际授权处理。
确认题显示的是《船票》乙修订稿，早先取得的是其底稿。
```

**10b　确实已转成只读讨论**

```text
【应用数据 · 本次操作范围】
本次仅讨论《船票》乙修订稿。保留原稿及手改，不交稿、不登记或写入作品。
```

**14　断线后只查实际处置**

```text
【应用数据 · 本次操作范围】
尚未核实这份稿的实际处置。先查原回执和正式内容，不要重交或重做决定。
```

**21　已读普通全文，缺分段位置**

```text
【应用数据 · 本次操作范围】
已经取得正文。要调分段还需用 read_chapter 的 formatting=true 取得相关页的换行位置。
```

- 08a 沿 [23A 的暂缓来源要求](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7009-L7011)。若缺的是正式确认的暂缓来源，沿用原先[第三维中的 23B 条件句](2026-12-29-effective-author-decisions-messages.md#changes)，不要同时发两次。
- 09a 是[第四维补读提示](2026-12-29-current-manuscript-messages.md#changes)在选区场景中的具体用法。10a 沿 [24 的当前限制](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7329-L7334)，10b 沿已办的[只读讨论结果](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7407-L7411)。二者不同时出现。
- 14 沿 [25B 的结果未知说明](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7696-L7704)。21 沿 [18D 的分段依据指引](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5795-L5805)。原件、第四维、回执或现有声明足以传达时，这里整条省略。
- 这 7 处是本次样例中用到的独立补充。其余动态条件随本次声明、选项、事实和原回执出现。实际限制已明时不再发抽象的“你只能使用当前工具”。调用不合法时在实际结果中给出针对这次操作的原因。原工具的其余条件句仍依定稿逐条使用。

### 4.1 如何对照已确认的 36 项

| 分工 | 主要发送位置 | 重点对照 |
|---|---|---|
| 01–06 角色、边界、发现和身份 | 当前角色的真实工具、合法查法、有据的用途限制 | 01、04a、10b、15a–b、后台实发 |
| 07–15 目标、位置和操作范围 | 目标及版本动态值、选择分支、对应工具的参数组合 | 02、04b、05、06、09、16、21 及 18A–D 各单项 |
| 16–21 可查范围、游标、取材与原话 | 返回的覆盖与来源、真实选项、短引用和必要查法 | 03、06–09、12b、13、26 原样登记示例 |
| 22–29 取舍、暂缓、亲选、确认和授权 | 20–24 和 27 的当次组合、真实原件及答后结果 | 07–15、19–20 |
| 30–36 内部稿、同批条件、结果和恢复 | 已核版本、当次结果、可补正字段、停止或查回路径 | 09b、11、14、16–21 和内部稿示例 |

### 4.2 哪些情况没有新的模型消息

- 能靠已有原文给意见时，模型可以直接回复。声明在，不必调用。没有工具调用就没有配对结果。
- 正在等作者回答而当前没有独立工作时，停在真实等待。作者暂存、翻题、仅在本机改动未发送，均不生成虚构的作者消息或新资格。
- 等待结束后只有在原委托或新输入确实需要继续判断时才重新请求。正式操作已经办成且没有余项时，直接保留真实结果，不为了展示能力变化再生成一轮。
- 工具未返回、断线或提交结果无法核准时，不制造一条失败回执。恢复时给当前已知状态和可用查法。已取消或无合法接续依据不自行开工。
- 后台任务没有前台委托，不能用后台结果假装主创已经看过原章。自检和整理不生成新的作者操作授权。

<a id="scenes"></a>

## 五、《落潮邮局》15 个场景展开为 28 个请求时点

01–15 沿[上一次核定的 15 个场景](2026-12-29-current-capabilities-context.md#scenes)。16–21 补充版本竞争、越界、补正、漏发确认、点选已办和分段位置。各例可以独立阅读。04–07、09 是沿乙稿手改的一条线。08、10、11 和 14 含替代分支。12b 是已有正式上一页后的一次续读，20 给出相应前页的例子。

**看一条连续关系。** 04a 只找到 D1、D2，04b 才能分别辨认 D2 的交付原文 V2O 和作者手改 V2H。05 确认选区后，18B 只接收替换文字、真实取材、交付用途和确认意图。06 读第三章不会换底稿。07 的答复不能直接当正式采用。09a 仅在缺口真实存在时补读，09b 沿同一选区交 D7。12a 办理 D7 后，只读书里现在的内容要走 07。不是所有请求都要走完这串步骤。

**样例怎样还原。** 每个时点的完整示例声明等于[本例共同查阅条件](#common)加该时点列出的声明。同名项以本次列出的整份取代，不能合并已经退出的字段。不沿用上一时点独有的声明。15b 另用隔离后的条件。共同部分只为避免在本页重复几十次相同原文。实际发给模型时是本次完整的原生 `tools` 数组，不发引用编号、差量、场景名和解释表。

每处均独立假设相应业务权限和真实材料已经核定，仅为展示当次组合。不能从没有列入某个例子的工具推出产品必须在此时禁用它。书名、稿件、章号、引用、版本、正文和结果均为虚构。提示若已在原处发出就省略。实参是主创可能提出的调用，并非应用预先发给主创的答案。回执仅在真实条件成立并确有后继请求时进入模型。

- [01 只想聊一聊](#cap-01) · [02 没有大纲也能顺写](#cap-02) · [03 妹妹和读者分别知道什么](#cap-03) · [04a 先找两份同名稿](#cap-04a) · [04b 读乙手改版，保留甲稿查法](#cap-04b) · [05 严格选区，只有替换一处](#cap-05) · [06 查第三章，不换底稿](#cap-06) · [07 作者保留这一次选择](#cap-07) · [08a 新题发出之前缺暂缓依据](#cap-08a)
- [08b 旧题待作者主动提，眼前是新题](#cap-08b) · [09a 答题后需恢复原选段](#cap-09a) · [09b 按答复修改指定一句](#cap-09b) · [10a 等待确认时作者要求改稿](#cap-10a) · [10b 确实已转成只读讨论](#cap-10b) · [11a 还欠一个不同的结尾](#cap-11a) · [11b 作者另要两稿择一确认](#cap-11b)
- [12a 明确采用已经交出的修订稿](#cap-12a) · [12b 采用后要看书里现在的文字](#cap-12b) · [13 只放开读者的知情范围](#cap-13) · [14 断线后只查实际处置](#cap-14) · [15a 同书新会话，只有题名](#cap-15a) · [15b 另一本同名书，没有可复用原件](#cap-15b)
- [16 操作在执行前失去版本依据](#cap-16) · [17 严格选段时误传改题字段](#cap-17) · [18 正文已留存，只补交付选择](#cap-18) · [19 稿已交出，只缺确认题](#cap-19) · [20 新稿已经被作者直接点选采用](#cap-20) · [21 已读普通全文，缺分段位置](#cap-21)

<a id="cap-01"></a>

### 01　只想聊一聊

作者说“我想听你说说，为什么姐妹重逢太平了？先别动稿。”

已取得所需场景和正式取舍。本例实际处于只读讨论。 沿用本次查证入口。无新增提示。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。其中本次关联的 `read_chapter`、`read_author_decisions` 保持原样。不另增声明。

**直接回应。** 没有工具调用，不生成工具回执。

后继处理　直接给文学判断。无需再次读取或专门发题。

<a id="cap-02"></a>

### 02　没有大纲也能顺写

作者说“不做大纲，接着写第七章，先给我看。”

已核准卷末位置，主创随稿选择。两项材料均可用。本例假设到达交付时已核过实际版本。 可写位置直接入 target。没有额外必填的章工作设计。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_structure",
      "description": "查本书的实际目录、章节顺序、空位、相邻章节和写作进度。需要核对本次准备写在哪里时，也可以核对具体章或拟建位置。\n作者问写到了哪里、某章前后是什么、哪里还没有正文，或需要跳写、补写、调整目录时使用。章号已经明确且只想读正文时直接读章。普通顺写新章可以随稿定位，无须先查完整目录。\n看章节顺序和前后关系用 chapters，看卷、章、场的挂接与空位用 structure，只要数量用 stats。核位只需指明准备写在哪里。按全书章号、已有章位或相邻关系选择，不用提供卷名、章名或场名。只查资料时不要选位。只有明确选定或切换本次拟写位置时才提供 for_operation。取材章不会自动变成拟写章。\nfacts 是本次实际读到的目录或统计资料。空章位、已有空章和已有正文是三种情况。有正文不代表这一章已经完成。children_known=false 表示下级位置尚不明确，chapter_seq_complete=false 时不能推算全书章号。只有收到 creation_target 才能说本次核定了拟写位置。选位不会建章、交稿或改正文。未核定时看位置、底稿或相邻关系的实际问题，无需补题名。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。\n本次新稿可按全书章序核位，沿已有章工作可选 P6。",
      "parameters": {
        "type": "object",
        "properties": {
          "facet": {
            "type": "string",
            "enum": [
              "chapters",
              "structure",
              "stats"
            ],
            "description": "chapters 查章节进度和相邻位置，structure 查实际对象与位置关系，stats 查作品统计。每次选一类。"
          },
          "for_operation": {
            "type": "string",
            "enum": [
              "write_new_prose",
              "revise_prose"
            ],
            "description": "新起稿选 write_new_prose，沿已有文字修改或追加选 revise_prose。查询参考资料时不要填。"
          },
          "target_ref": {
            "type": "string",
            "enum": [
              "P6"
            ],
            "description": "查具体章或章位时选本次提供的章或章位引用。查结构时选真实对象或位置引用。查统计不用填。 本次可选（数据）{\"P6\":\"第一卷第六章《空袋》\"}"
          },
          "expected_chapter_seq": {
            "type": "integer",
            "minimum": 1,
            "description": "作者明确给出全书章号时，核实所选对象是否对应这个章号。不能拿卷内分章稿的序号代替。"
          },
          "chapter_target": {
            "type": "object",
            "properties": {
              "kind": {
                "type": "string",
                "enum": [
                  "chapter_seq"
                ]
              },
              "chapter_seq": {
                "type": "integer",
                "minimum": 1,
                "description": "按全书章号核对位置。看结果分清已有章、空章位和可建新章。"
              }
            },
            "required": [
              "kind",
              "chapter_seq"
            ],
            "additionalProperties": false,
            "description": "指明拟写的新章位置。与已有目标引用、章号复核和续页参数分开使用。只选本次提供的一种位置写法。"
          }
        },
        "required": [
          "facet"
        ],
        "additionalProperties": false,
        "oneOf": [
          {
            "properties": {
              "facet": {
                "enum": [
                  "chapters"
                ]
              }
            },
            "not": {
              "anyOf": [
                {
                  "required": [
                    "for_operation"
                  ]
                },
                {
                  "required": [
                    "chapter_target"
                  ]
                },
                {
                  "required": [
                    "expected_chapter_seq"
                  ]
                }
              ]
            }
          },
          {
            "properties": {
              "facet": {
                "enum": [
                  "structure"
                ]
              }
            },
            "not": {
              "anyOf": [
                {
                  "required": [
                    "for_operation"
                  ]
                },
                {
                  "required": [
                    "chapter_target"
                  ]
                },
                {
                  "required": [
                    "expected_chapter_seq"
                  ]
                }
              ]
            }
          },
          {
            "properties": {
              "facet": {
                "enum": [
                  "stats"
                ]
              }
            },
            "maxProperties": 1
          },
          {
            "properties": {
              "facet": {
                "enum": [
                  "chapters"
                ]
              },
              "for_operation": {
                "enum": [
                  "write_new_prose"
                ]
              }
            },
            "required": [
              "for_operation",
              "chapter_target"
            ],
            "not": {
              "anyOf": [
                {
                  "required": [
                    "target_ref"
                  ]
                },
                {
                  "required": [
                    "expected_chapter_seq"
                  ]
                }
              ]
            }
          },
          {
            "properties": {
              "facet": {
                "enum": [
                  "chapters"
                ]
              },
              "for_operation": {
                "enum": [
                  "revise_prose"
                ]
              }
            },
            "required": [
              "target_ref",
              "for_operation"
            ],
            "not": {
              "required": [
                "chapter_target"
              ]
            }
          }
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "write_new_prose",
      "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要另写一版时用。续接、修改或重写指定稿时沿原稿处理，未入书的稿也有原件。修订受阻不要改用新建。只讨论就直接回答。\n先对照作者委托和本次位置。取材不改变写作位置。接住前文留下的后果，结合人物此刻的处境和作者最新方向写好这一场。缺关键依据再查，无须先列大纲、做章设计或建目录。\n从本次可写位置中选一处。即使只有一处，也要核对作者要写的是否就是这里。\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n要给作者看就直接交稿。只有自己还要推敲时才内部试写。\n核对回执中的位置、稿件和交付结果。内部试写还没交稿。交稿和发出确认题都还没入书。作者只要看稿时，交出原件即可，不在对话里重抄。结果不明先回查原记录，不重复提交。",
      "parameters": {
        "type": "object",
        "properties": {
          "target": {
            "type": "integer",
            "enum": [
              7
            ],
            "description": "只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）[{\"value\":7,\"label\":\"第一卷《末班船》· 第六章《空袋》之后新建全书第七章，需拟章名\"}]"
          },
          "chapter_title": {
            "type": "string",
            "minLength": 1,
            "description": "填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。"
          },
          "body": {
            "type": "string",
            "minLength": 1,
            "description": "写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单或稿外解释。"
          },
          "used_materials": {
            "type": "array",
            "items": {
              "type": "string",
              "enum": [
                "M1",
                "M2"
              ]
            },
            "uniqueItems": true,
            "description": "只选实际用到的本次材料短引用，包括影响写法的取舍和留白。没有用到才填 []。只读过、只用来定位的不要选。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第六章末 · 许梨买下船票\"},{\"ref\":\"M2\",\"label\":\"作者取舍 · 第一卷不要揭开代寄人的身份\"}]"
          },
          "purpose": {
            "type": "string",
            "enum": [
              "deliver",
              "draft"
            ],
            "description": "deliver 把稿件交给作者。draft 只在内部试写，不传确认或答后字段。作者说“先写一版给我看”用 deliver。"
          },
          "request_confirmation": {
            "type": "boolean",
            "description": "false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"
          },
          "after_answer": {
            "type": "string",
            "enum": [
              "continue",
              "finish"
            ],
            "description": "答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"
          }
        },
        "required": [
          "target",
          "chapter_title",
          "body",
          "used_materials",
          "purpose"
        ],
        "additionalProperties": false,
        "oneOf": [
          {
            "properties": {
              "purpose": {
                "enum": [
                  "draft"
                ]
              }
            },
            "not": {
              "anyOf": [
                {
                  "required": [
                    "request_confirmation"
                  ]
                },
                {
                  "required": [
                    "after_answer"
                  ]
                }
              ]
            }
          },
          {
            "properties": {
              "purpose": {
                "enum": [
                  "deliver"
                ]
              },
              "request_confirmation": {
                "enum": [
                  false
                ]
              }
            },
            "required": [
              "request_confirmation"
            ],
            "not": {
              "required": [
                "after_answer"
              ]
            }
          },
          {
            "properties": {
              "purpose": {
                "enum": [
                  "deliver"
                ]
              },
              "request_confirmation": {
                "enum": [
                  true
                ]
              }
            },
            "required": [
              "request_confirmation",
              "after_answer"
            ]
          }
        ]
      }
    }
  }
]
```

**一次调用示例**　`write_new_prose`

```json
{
  "target": 7,
  "chapter_title": "船票",
  "body": "许禾数出了两张票钱。\n“少一张。”售票员说。\n“她的呢？”\n“昨天她自己买了。”",
  "used_materials": [
    "M1",
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "summary": "第一卷《末班船》拟建第七章《船票》已交稿，作者可读。未发确认题，未入书。",
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D1",
      "position": "第一卷《末班船》拟建第七章《船票》",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O02",
  "budget_after": null
}
```

后继处理　交付后可以查 D1。未入书，正式第七章仍不能当作已存在。 这份稿的交付回执只在必要的交前复核完成并且真实交付后出现，不能由发起调用直接推出。

<a id="cap-03"></a>

### 03　妹妹和读者分别知道什么

作者说“许梨这时知道信里是什么吗？”

已经核实 C2 是许梨，At1 是交钥匙前，Read6 是第六章末。 只查这件消息。人物引用、故事时点与读者位置分开。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。其中本次关联的 `find_characters`、`read_information_gap` 保持原样。不另增声明。

**一次调用示例**　`read_information_gap`

```json
{
  "query": "母亲的信写了什么",
  "character_refs": [
    "C2"
  ],
  "at_ref": "At1",
  "reader_at_ref": "Read6"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_information_gap",
      "summary": "已查到许梨见过信封，没查到她看过信中内容的依据。",
      "truth": "当前只核到信封，未核实信中内容。",
      "characters": [
        {
          "ref": "C2",
          "knowledge": "看过信封，是否另知内容未核实。"
        }
      ],
      "reader": "第六章写到信封，未给信的内容。",
      "limits": [],
      "plans": []
    },
    "source_refs": [],
    "versions": {},
    "coverage": {
      "scope": "交钥匙前与第六章末"
    },
    "omissions": []
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O03",
  "budget_after": null
}
```

后继处理　主创判断是否需要补查原章。不能写成她肯定不知。

<a id="cap-04a"></a>

### 04a　先找两份同名稿

作者说“沿我发的乙稿手改版，参考甲稿里的迟疑。”

作者在主对话中提到《船票》，本次还没有可用的原件引用。 有查找入口，无凭空可选的原件。

**应用在相关材料旁补充**

```text
【应用数据 · 本次操作范围】
查交付原件可先用 search_deliveries 定位。本次尚无可直接读取的原件引用。
```

**本次声明。** 沿[本书查阅条件](#samebase)。其中本次关联的 `search_deliveries` 保持原样。不另增声明。

**一次调用示例**　`search_deliveries`

```json
{
  "query": "船票"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到2份交付稿。按各份线索辨认，不按列表位置选稿。有同名或片段相同的稿件。请对照交付时间、目标和修订来源，必要时分别读原件。本次条件下可核实的命中已返回完。要核对稿件内容、手改或实际处置，用 read_delivery 读取所选原件。",
      "material_kind": "delivery_search",
      "query": "船票",
      "matches": [
        {
          "artifact_ref": "D1",
          "title": "船票",
          "artifact_type": "prose_fragment",
          "draft_number": 1,
          "source": "昨晚的对话",
          "source_delivered_at": "2026-12-28T19:10:00+08:00",
          "target": "拟建第七章",
          "match_in": "题名",
          "snippet": "船票"
        },
        {
          "artifact_ref": "D2",
          "title": "船票",
          "artifact_type": "prose_fragment",
          "draft_number": 2,
          "source": "昨晚的对话",
          "source_delivered_at": "2026-12-28T20:10:00+08:00",
          "target": "拟建第七章",
          "match_in": "题名",
          "snippet": "船票"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "D1"
      },
      {
        "ref": "D2"
      }
    ],
    "versions": {},
    "coverage": {
      "scope": "本书交付稿，题名或可见内容含“船票”",
      "returned": 2,
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O04a",
  "budget_after": null
}
```

后继处理　下一次可读 D1 或 D2。查找本身没有选稿。

<a id="cap-04b"></a>

### 04b　读乙手改版，保留甲稿查法

作者说“沿我发的乙稿手改版，参考甲稿里的迟疑。”

D2 原稿与手改须辨认。D1 是单独的甲稿。作者指明那次手改，主创先读乙的结尾。 D2 可选原件与手改。D1 无需另选版本。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n需要选版才填 version_ref。核对原稿和手改的区别，别默认读交付原文或最近的手改。\n只需要结尾时可选 ending。要整体重写，须从头核齐同一版。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n读参考稿不会切换底稿。恢复一处旧句时，先核对参考原句，再核对底稿上要改的范围。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D2",
              "D1"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D2\",\"label\":\"《船票》乙稿，有作者已提交的手改版\"},{\"value\":\"D1\",\"label\":\"《船票》甲稿，完整交付原稿\"}]"
          },
          "version_ref": {
            "type": "string",
            "enum": [
              "V2O",
              "V2H"
            ],
            "description": "只在这份稿需要选版时填写。只选属于该稿的版本。本次可选版本（数据）[{\"value\":\"V2O\",\"label\":\"D2 交付原稿\"},{\"value\":\"V2H\",\"label\":\"D2 作者随发言二提交的手改版\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "ending",
              "sources",
              "result"
            ],
            "description": "ending 只读这一版连续正文的结尾。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "oneOf": [
          {
            "required": [
              "artifact_ref",
              "version_ref"
            ],
            "properties": {
              "artifact_ref": {
                "enum": [
                  "D2"
                ]
              },
              "version_ref": {
                "enum": [
                  "V2O"
                ]
              },
              "view": {
                "enum": [
                  "ending"
                ]
              }
            }
          },
          {
            "required": [
              "artifact_ref",
              "version_ref"
            ],
            "properties": {
              "artifact_ref": {
                "enum": [
                  "D2"
                ]
              },
              "version_ref": {
                "enum": [
                  "V2H"
                ]
              },
              "view": {
                "enum": [
                  "ending"
                ]
              }
            }
          },
          {
            "required": [
              "artifact_ref",
              "view"
            ],
            "properties": {
              "artifact_ref": {
                "enum": [
                  "D2"
                ]
              },
              "view": {
                "enum": [
                  "sources",
                  "result"
                ]
              }
            },
            "not": {
              "anyOf": [
                {
                  "required": [
                    "version_ref"
                  ]
                }
              ]
            }
          },
          {
            "required": [
              "artifact_ref"
            ],
            "properties": {
              "artifact_ref": {
                "enum": [
                  "D1"
                ]
              },
              "view": {
                "enum": [
                  "ending",
                  "sources",
                  "result"
                ]
              }
            },
            "not": {
              "anyOf": [
                {
                  "required": [
                    "version_ref"
                  ]
                }
              ]
            }
          }
        ]
      }
    }
  }
]
```

**一次调用示例**　`read_delivery`

```json
{
  "artifact_ref": "D2",
  "version_ref": "V2H",
  "view": "ending"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "artifact_ref": "D2",
      "version_ref": "V2H",
      "decision_state": "pending",
      "view": "ending",
      "material_kind": "delivery_original",
      "title": "船票",
      "artifact_type": "prose_fragment",
      "edit_source": {
        "label": "作者随发言二提交的手改"
      },
      "summary": "读到《船票》乙稿手改版的实际末尾，前文尚未核齐。",
      "segments": [
        {
          "ref": "t1",
          "kind": "text",
          "text": "许梨把钥匙搁在窗台上。她抬头看了姐姐一眼。船笛响了，许禾的手还停在半空。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "D2"
      }
    ],
    "versions": {
      "D2": "V2H"
    },
    "coverage": {
      "scope": "乙稿手改版的末段",
      "more": false,
      "reaches_end": true
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O04b",
  "budget_after": null
}
```

后继处理　当前只读到乙稿末段。甲稿可以另读，不改变底稿。

<a id="cap-05"></a>

### 05　严格选区，只有替换一处

作者说“只改圈住的那一句。”

乙稿手改版 D2 的选段已核准，作者已圈选。主创为核对选段前后的动作，主动查看邻文。 18B 不提供跨稿目标、改题或另接末尾。本次没有可供选用的文学引用。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n已标明作者所指版本的稿件，直接按该引用读。别把手改前的原文当成这次底稿。\n选 selection 核对作者圈定的原字。看到邻文也不能扩大修改范围。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D2"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D2\",\"label\":\"拟建第七章《船票》乙稿 · 已绑定作者发来的手改版及选区\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "selection",
              "sources",
              "result"
            ],
            "description": "selection 读本次已提交的选段及允许查看的邻文。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "revise_prose",
      "description": "按作者要求替换本次圈定的文字。保留选区外的原文和手改。只读到的其他问题可在交稿后指出，不要替作者扩大范围。\n只改作者圈定的这一段。body 写整个选区改后的文字，不抄选区外原文，不另选底稿或位置。选区（数据）{\"label\":\"拟建第七章《船票》乙稿 · 作者手改版\",\"selected_text\":\"她抬头看了姐姐一眼。\"}\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
      "parameters": {
        "type": "object",
        "properties": {
          "body": {
            "type": "string",
            "description": "只写选区替换后的全部文字，保留所需换行。",
            "minLength": 1
          },
          "used_materials": {
            "type": "array",
            "items": {
              "type": "string"
            },
            "maxItems": 0,
            "description": "本次没有可选取材，未另取材填 []。选区底稿由应用核对。"
          },
          "purpose": {
            "type": "string",
            "enum": [
              "deliver"
            ],
            "description": "本次只可交给作者，填 deliver。"
          },
          "request_confirmation": {
            "type": "boolean",
            "enum": [
              false
            ],
            "description": "本次交稿只能填 false，不传 after_answer。"
          }
        },
        "required": [
          "body",
          "used_materials",
          "purpose",
          "request_confirmation"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

**一次调用示例**　`read_delivery`

```json
{
  "artifact_ref": "D2",
  "view": "selection"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《船票》乙稿的作者手改版。选段已核齐，邻文只供理解。",
      "artifact_ref": "D2",
      "view": "selection",
      "material_kind": "delivery_original",
      "artifact_type": "prose_fragment",
      "title": "船票",
      "mode": "create",
      "edit_source": {
        "label": "作者随发言二提交的手改"
      },
      "decision_state": "pending",
      "segments": [
        {
          "ref": "t1",
          "kind": "text",
          "text": "许梨把钥匙搁在窗台上。她抬头看了姐姐一眼。船笛响了，许禾的手还停在半空。",
          "selected_text": "她抬头看了姐姐一眼。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "D2"
      }
    ],
    "versions": {
      "D2": "V2H"
    },
    "coverage": {
      "scope": "本次选段及邻文",
      "reaches_end": true,
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O05",
  "budget_after": null
}
```

后继处理　选段内容仍以原字为准。选区两侧只能帮助理解。

<a id="cap-06"></a>

### 06　查第三章，不换底稿

作者说“回头看看第三章停电的时候她认没认出姐姐。”

与 05 同一底稿和选区。尚未取得第三章段落。 发出读取时，这次新查的材料尚未出现。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。其中本次关联的 `read_chapter` 保持原样。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n已标明作者所指版本的稿件，直接按该引用读。别把手改前的原文当成这次底稿。\n选 selection 核对作者圈定的原字。看到邻文也不能扩大修改范围。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D2"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D2\",\"label\":\"拟建第七章《船票》乙稿 · 已绑定作者发来的手改版及选区\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "selection",
              "sources",
              "result"
            ],
            "description": "selection 读本次已提交的选段及允许查看的邻文。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "revise_prose",
      "description": "按作者要求替换本次圈定的文字。保留选区外的原文和手改。只读到的其他问题可在交稿后指出，不要替作者扩大范围。\n只改作者圈定的这一段。body 写整个选区改后的文字，不抄选区外原文，不另选底稿或位置。选区（数据）{\"label\":\"拟建第七章《船票》乙稿 · 作者手改版\",\"selected_text\":\"她抬头看了姐姐一眼。\"}\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
      "parameters": {
        "type": "object",
        "properties": {
          "body": {
            "type": "string",
            "description": "只写选区替换后的全部文字，保留所需换行。",
            "minLength": 1
          },
          "used_materials": {
            "type": "array",
            "items": {
              "type": "string"
            },
            "maxItems": 0,
            "description": "本次没有可选取材，未另取材填 []。选区底稿由应用核对。"
          },
          "purpose": {
            "type": "string",
            "enum": [
              "deliver"
            ],
            "description": "本次只可交给作者，填 deliver。"
          },
          "request_confirmation": {
            "type": "boolean",
            "enum": [
              false
            ],
            "description": "本次交稿只能填 false，不传 after_answer。"
          }
        },
        "required": [
          "body",
          "used_materials",
          "purpose",
          "request_confirmation"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

**一次调用示例**　`read_chapter`

```json
{
  "chapter_seq": 3
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_chapter",
      "summary": "读到第三章《黑灯》的相关原段，尚有后文。",
      "chapter_seq": 3,
      "chapter_id": "P3",
      "segments": [
        {
          "ref": "t1",
          "kind": "text",
          "text": "停电的时候，许梨还在邮局。姐姐的影子一上窗台，她就认出来了。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "P3"
      }
    ],
    "versions": {
      "P3": "P3v1"
    },
    "coverage": {
      "scope": "第三章开头",
      "more": true,
      "reaches_end": false
    },
    "omissions": [],
    "next_cursor": "N3"
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O06",
  "budget_after": null
}
```

后继处理　收到实际原段、材料核准后才可选 M3。续读只用 N3。

<a id="cap-07"></a>

### 07　作者保留这一次选择

作者说“可以让许梨自己拿主意。她有没有看见姐姐，先问我。”

第三章原文可取材，但无法证明第七章做了什么。作者明确保留本次选择。 已有实读材料 M3，原章出现 N3 续读入口。依赖答案的修改等待作者选择。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_chapter",
      "description": "读取本书某一章的正式原文、场景顺序和版本。用原文核实人物言行、时间地点和前后因果，或取得本次修改需要的底稿。只读这一章不会把它选成拟写目标。\n已知章节、搜索片段不足以解释上下文，或准备在已有章写首场、追加、改写、排版时使用。作者要改的是尚未入书的交付稿时，读那份交付原件。只问当时怎么构思时，才单独查随稿留存的历史工作设计。\n已知准确全书章号就按章号读。已有读章入口时直接用给出的参数。修订正式章时，在作者最新发言后读准同一版底稿。局部改字读到相应完整段落，章末追加读到末页，整章替换读全同一版。已有空章也要先核对。选位参数不要传给本工具。\nsegments 按原顺序给出正文。只在实际返回的范围内引用。文字、原文分隔和合成的场间分隔要区分。没有引用的片段不能直接指定修改。看到末页不代表前面都读过。author_attributions 是作者对人物归属的纠正，不能把它说成原文已经改了。章纲和历史工作设计只说明曾怎样规划。需要核对正式规划时，沿本章提供的入口查阅。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。",
      "parameters": {
        "type": "object",
        "properties": {
          "chapter_seq": {
            "type": "integer",
            "minimum": 1,
            "description": "当前全书的章序。章序未定时先查目录。不要用卷内大纲的序号代替。"
          },
          "chapter_id": {
            "type": "string",
            "enum": [
              "P3",
              "P6"
            ],
            "description": "使用本次提供的读章参数中的章节编号。若同时传章号，两者必须指向同一章。 本次可选（数据）{\"P3\":\"第三章《黑灯》\",\"P6\":\"第六章《空袋》\"}"
          },
          "formatting": {
            "type": "boolean",
            "enum": [
              true
            ],
            "description": "只改排版时填 true，连同原文取得本页可用的换行边界。普通阅读省略。"
          },
          "working_design_only": {
            "type": "boolean",
            "enum": [
              true
            ],
            "description": "只查随入书稿留存的工作设计时填 true。此时只给章节定位，不带正文偏移或排版参数。"
          },
          "cursor": {
            "type": "string",
            "enum": [
              "N3"
            ],
            "description": "只传上次返回的 next_cursor，接着读同一章、同一版和同一种正文视图。无需重填章号、章节编号或排版参数。 本次可续读（数据）N3 · 第三章《黑灯》后页。"
          }
        },
        "additionalProperties": false,
        "oneOf": [
          {
            "anyOf": [
              {
                "required": [
                  "chapter_seq"
                ]
              },
              {
                "required": [
                  "chapter_id"
                ]
              }
            ],
            "allOf": [
              {
                "not": {
                  "required": [
                    "cursor"
                  ]
                }
              },
              {
                "not": {
                  "required": [
                    "formatting",
                    "working_design_only"
                  ]
                }
              }
            ]
          },
          {
            "required": [
              "cursor"
            ],
            "maxProperties": 1
          }
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "ask_author",
      "description": "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。\n作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。\n一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。\n现在只问一题并等答，填 question 和 after_answer，不填 mode。不要先登记再等同一道题。\n一次要准备多题时，逐题用 mode=register，可以同批提出。先核对每题回执，缺哪题只补哪题。后题须等答案才能拟定，或作者要求答后才问，就先问前题再判断。\n自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。\n先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。",
      "parameters": {
        "type": "object",
        "properties": {
          "question": {
            "type": "string",
            "minLength": 1,
            "description": "直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。"
          },
          "replies": {
            "type": "array",
            "minItems": 1,
            "description": "有助于选择时才给选项。开放题省略，始终允许自由回答。",
            "items": {
              "type": "object",
              "properties": {
                "answer": {
                  "type": "string",
                  "minLength": 1,
                  "description": "作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。"
                },
                "effect": {
                  "type": "string",
                  "minLength": 1,
                  "description": "用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。"
                }
              },
              "required": [
                "answer"
              ],
              "additionalProperties": false
            }
          },
          "after_answer": {
            "type": "string",
            "enum": [
              "continue",
              "finish"
            ],
            "description": "continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。"
          },
          "mode": {
            "type": "string",
            "enum": [
              "register"
            ],
            "description": "register 只登记本题，不等答，不填 after_answer。"
          },
          "independent": {
            "type": "boolean",
            "description": "前题暂时跳过时，这题仍能独立回答就填 true，依赖前题填 false。不要把排列顺序当成依赖。"
          }
        },
        "additionalProperties": false,
        "oneOf": [
          {
            "required": [
              "question",
              "after_answer"
            ],
            "not": {
              "anyOf": [
                {
                  "required": [
                    "mode"
                  ]
                },
                {
                  "required": [
                    "independent"
                  ]
                }
              ]
            }
          },
          {
            "required": [
              "question",
              "mode"
            ],
            "properties": {
              "mode": {
                "enum": [
                  "register"
                ]
              }
            },
            "not": {
              "anyOf": [
                {
                  "required": [
                    "after_answer"
                  ]
                }
              ]
            }
          }
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n已标明作者所指版本的稿件，直接按该引用读。别把手改前的原文当成这次底稿。\n选 selection 核对作者圈定的原字。看到邻文也不能扩大修改范围。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D2"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D2\",\"label\":\"拟建第七章《船票》乙稿 · 已绑定作者发来的手改版及选区\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "selection",
              "sources",
              "result"
            ],
            "description": "selection 读本次已提交的选段及允许查看的邻文。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  }
]
```

**一次调用示例**　`ask_author`

```json
{
  "question": "这次许梨看见姐姐伸手了吗？",
  "after_answer": "continue"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "本题已登记，已请求等待作者答复。请勿重复提问。",
      "status": "open",
      "question_ref": "Q1",
      "question_refs": [
        "Q1"
      ],
      "after_answer": "continue",
      "wait": "awaiting_author"
    },
    "source_refs": [
      {
        "ref": "Q1"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O07",
  "budget_after": null
}
```

后继处理　Q1 已请求等待。在真实答复到达前，不能代定依赖这项选择的动作。

<a id="cap-08a"></a>

### 08a　新题发出之前缺暂缓依据

作者说“先问我她这时候看到了没有。”

本书有一项未定选择。没有合格的当前来源，暂不允许先发新题。读口和其他上下文尚未提示这项条件。 只说明新题或重提前缺什么，不强制把已有问题全部问一遍。

**应用在相关材料旁补充**

```text
【应用数据 · 本次操作范围】
本书有稍后决定。发新题或重提前，先查作者取舍中的暂缓事项。
查阅暂缓　read_author_decisions({"view":"later"})
```

**本次声明。** 沿[本书查阅条件](#samebase)。其中本次关联的 `read_author_decisions` 保持原样。不另增声明。

**一次调用示例**　`read_author_decisions`

```json
{
  "view": "later"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_author_decisions",
      "summary": "本页读到暂缓事项1项。未查已定取舍。",
      "later": [
        {
          "ref": "L1",
          "revision_ref": "L1v2",
          "data": {
            "statement": "许梨是否离岛？",
            "scope": {
              "kind": "work"
            },
            "timing": {
              "quote": "这件事等我自己提。"
            },
            "options": []
          }
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {
      "scope": "本书当前暂缓",
      "more": false
    },
    "omissions": []
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O08a",
  "budget_after": null
}
```

后继处理　后续不再催查同版。只按最新约定处理原问题。

<a id="cap-08b"></a>

### 08b　旧题待作者主动提，眼前是新题

作者说“先问我她这时候看到了没有。”

08a 的 L1 是去留，作者尚未主动重提。当前只列可办的新题来源，须由主创判断是否无关。 旧的查阅提示已退出。没有自动选择 L1，也没有把它默认为新题。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。其中本次关联的 `read_author_decisions` 保持原样。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "ask_author",
      "description": "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。\n作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。\n一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。\n现在只问一题并等答，填 question 和 after_answer，不填 mode。不要先登记再等同一道题。\n一次要准备多题时，逐题用 mode=register，可以同批提出。先核对每题回执，缺哪题只补哪题。后题须等答案才能拟定，或作者要求答后才问，就先问前题再判断。\n作者改过再谈时机，按新约定处理。若要求等他主动提，不因旧节点到达而追问。若当前必须提前定案，先说明冲突，不擅自选边。\n自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。\n先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。",
      "parameters": {
        "type": "object",
        "properties": {
          "question": {
            "type": "string",
            "minLength": 1,
            "description": "直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。"
          },
          "replies": {
            "type": "array",
            "minItems": 1,
            "description": "有助于选择时才给选项。开放题省略，始终允许自由回答。",
            "items": {
              "type": "object",
              "properties": {
                "answer": {
                  "type": "string",
                  "minLength": 1,
                  "description": "作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。"
                },
                "effect": {
                  "type": "string",
                  "minLength": 1,
                  "description": "用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。"
                }
              },
              "required": [
                "answer"
              ],
              "additionalProperties": false
            }
          },
          "after_answer": {
            "type": "string",
            "enum": [
              "continue",
              "finish"
            ],
            "description": "continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。"
          },
          "mode": {
            "type": "string",
            "enum": [
              "register"
            ],
            "description": "register 只登记本题，不等答，不填 after_answer。"
          },
          "independent": {
            "type": "boolean",
            "description": "前题暂时跳过时，这题仍能独立回答就填 true，依赖前题填 false。不要把排列顺序当成依赖。"
          },
          "later_ref": {
            "type": "string",
            "enum": [
              "new"
            ],
            "description": "本次只可提出已确认与暂缓事项无关的新问题，填 new。"
          }
        },
        "additionalProperties": false,
        "oneOf": [
          {
            "required": [
              "question",
              "after_answer"
            ],
            "not": {
              "anyOf": [
                {
                  "required": [
                    "mode"
                  ]
                },
                {
                  "required": [
                    "independent"
                  ]
                }
              ]
            }
          },
          {
            "required": [
              "question",
              "mode"
            ],
            "properties": {
              "mode": {
                "enum": [
                  "register"
                ]
              }
            },
            "not": {
              "anyOf": [
                {
                  "required": [
                    "after_answer"
                  ]
                }
              ]
            }
          }
        ],
        "required": [
          "later_ref"
        ]
      }
    }
  }
]
```

**一次调用示例**　`ask_author`

```json
{
  "question": "这次许梨看见姐姐伸手了吗？",
  "after_answer": "continue",
  "later_ref": "new"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "本题已登记，已请求等待作者答复。请勿重复提问。",
      "status": "open",
      "question_ref": "Q1",
      "question_refs": [
        "Q1"
      ],
      "after_answer": "continue",
      "wait": "awaiting_author"
    },
    "source_refs": [
      {
        "ref": "Q1"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O08b",
  "budget_after": null
}
```

后继处理　已请求等待。没答之前不能替作者作出这一选择。

<a id="cap-09a"></a>

### 09a　答题后需恢复原选段

作者说“看见了，装作没看见。”

原目标未变，乙稿手改版选区原字已移出本次可用范围。原材料和读取入口仍能核实。 暂不开放对这个选区的写入。保留同一稿的读取入口。

**应用在相关材料旁补充**

```text
【应用数据 · 本次操作范围】
本次修订仍指向《船票》乙稿手改版。当前没有完整的选区原字。可用 read_delivery 读取这份稿的 selection。
```

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n已标明作者所指版本的稿件，直接按该引用读。别把手改前的原文当成这次底稿。\n选 selection 核对作者圈定的原字。看到邻文也不能扩大修改范围。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D2"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D2\",\"label\":\"拟建第七章《船票》乙稿 · 已绑定作者发来的手改版及选区\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "selection",
              "sources",
              "result"
            ],
            "description": "selection 读本次已提交的选段及允许查看的邻文。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  }
]
```

**一次调用示例**　`read_delivery`

```json
{
  "artifact_ref": "D2",
  "view": "selection"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《船票》乙稿的作者手改版。选段已核齐，邻文只供理解。",
      "artifact_ref": "D2",
      "view": "selection",
      "material_kind": "delivery_original",
      "artifact_type": "prose_fragment",
      "title": "船票",
      "mode": "create",
      "edit_source": {
        "label": "作者随发言二提交的手改"
      },
      "decision_state": "pending",
      "segments": [
        {
          "ref": "t1",
          "kind": "text",
          "text": "许梨把钥匙搁在窗台上。她抬头看了姐姐一眼。船笛响了，许禾的手还停在半空。",
          "selected_text": "她抬头看了姐姐一眼。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "D2"
      }
    ],
    "versions": {
      "D2": "V2H"
    },
    "coverage": {
      "scope": "本次选段及邻文",
      "reaches_end": true,
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O09a",
  "budget_after": null
}
```

后继处理　回读后按同一稿、同一版、同一范围核准。原字和合法依据仍在时跳过这一步。

<a id="cap-09b"></a>

### 09b　按答复修改指定一句

作者说“看见了，装作没看见。”

D2 手改选区已核准。第三章原段 M3 当前仍合格。本例主创实际采用它，章稿已按原机制核完，以下展示交付的对应结果。 补读提示已退出。原创作问题已答，当前只改原选区。合格取材只选本次实际使用的 M3。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n已标明作者所指版本的稿件，直接按该引用读。别把手改前的原文当成这次底稿。\n选 selection 核对作者圈定的原字。看到邻文也不能扩大修改范围。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D2"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D2\",\"label\":\"拟建第七章《船票》乙稿 · 已绑定作者发来的手改版及选区\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "selection",
              "sources",
              "result"
            ],
            "description": "selection 读本次已提交的选段及允许查看的邻文。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "revise_prose",
      "description": "按作者要求替换本次圈定的文字。保留选区外的原文和手改。只读到的其他问题可在交稿后指出，不要替作者扩大范围。\n只改作者圈定的这一段。body 写整个选区改后的文字，不抄选区外原文，不另选底稿或位置。选区（数据）{\"label\":\"拟建第七章《船票》乙稿 · 作者手改版\",\"selected_text\":\"她抬头看了姐姐一眼。\"}\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
      "parameters": {
        "type": "object",
        "properties": {
          "body": {
            "type": "string",
            "description": "只写选区替换后的全部文字，保留所需换行。",
            "minLength": 1
          },
          "used_materials": {
            "type": "array",
            "items": {
              "type": "string",
              "enum": [
                "M3"
              ]
            },
            "uniqueItems": true,
            "description": "只选本次真正用到的材料，包括影响写法的取舍和留白。只用来定位的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M3\",\"label\":\"第三章《黑灯》已读原段 · 停电时许梨认出门边的影子\"}]"
          },
          "purpose": {
            "type": "string",
            "enum": [
              "deliver"
            ],
            "description": "本次只可交给作者，填 deliver。"
          },
          "request_confirmation": {
            "type": "boolean",
            "enum": [
              false
            ],
            "description": "本次交稿只能填 false，不传 after_answer。"
          }
        },
        "required": [
          "body",
          "used_materials",
          "purpose",
          "request_confirmation"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

**一次调用示例**　`revise_prose`

```json
{
  "body": "姐姐的影子刚落上窗台，许梨就低下头，去抠钥匙齿里的一点白漆。",
  "used_materials": [
    "M3"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D7",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D2",
        "source": "已提交手改版"
      },
      "changes": [
        {
          "item": 1,
          "ref": "选区",
          "before": "她抬头看了姐姐一眼。",
          "after": "姐姐的影子刚落上窗台，许梨就低下头，去抠钥匙齿里的一点白漆。"
        }
      ],
      "summary": "仅替换拟建第七章《船票》乙稿手改版的选区，选区外原文不变。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O09b",
  "budget_after": null
}
```

后继处理　D7 是从 D2 手改版派生的新交付。尚未入书，不自动发题。 这份稿的交付回执只在必要的交前复核完成并且真实交付后出现，不能由发起调用直接推出。

<a id="cap-10a"></a>

### 10a　等待确认时作者要求改稿

作者说“先别定稿，把她递钥匙的动作改掉。”

原确认显示 D7，前次读过的是 D2。没有任何已提交的只读转换。本例没有可用的关题操作。 原题保留，先取得 D7。不能把希望修改当前稿理解成结束确认只作讨论。

**应用在相关材料旁补充**

```text
【应用数据 · 本次操作范围】
本次不能直接结束该确认。改稿沿所指版本办理，已有明确决定按实际授权处理。
确认题显示的是《船票》乙修订稿，早先取得的是其底稿。
```

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n只需要结尾时可选 ending。要整体重写，须从头核齐同一版。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D7"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D7\",\"label\":\"《船票》乙修订稿 · 从乙手改版修订，拟建第七章\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "ending",
              "sources",
              "result"
            ],
            "description": "ending 只读这一版连续正文的结尾。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  }
]
```

**一次调用示例**　`read_delivery`

```json
{
  "artifact_ref": "D7"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《船票》乙修订稿的交付原文。本页只覆盖原件中的这一段。还有后页，续读只传 cursor=C7。",
      "artifact_ref": "D7",
      "material_kind": "delivery_original",
      "artifact_type": "prose_fragment",
      "mode": "create",
      "title": "船票",
      "decision_state": "pending",
      "revision_source": {
        "artifact_ref": "D2"
      },
      "segments": [
        {
          "ref": "t1",
          "kind": "text",
          "text": "许梨把钥匙搁在窗台上。姐姐的影子刚落上窗台，许梨就低下头，去抠钥匙齿里的一点白漆。船笛响了，许禾的手还停在半空。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "D7"
      }
    ],
    "versions": {},
    "coverage": {
      "scope": "第七章交钥匙段",
      "more": true
    },
    "omissions": [],
    "next_cursor": "C7"
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O10a",
  "budget_after": null
}
```

后继处理　完整段落可作为局改依据，执行还需核本次目标和范围。未读全不开放整稿重写。

<a id="cap-10b"></a>

### 10b　确实已转成只读讨论

作者说“不用再等定稿了。只想谈谈这一段，不交新稿。”

另一条分支。24 已按作者真实选择办成只读讨论。现有原文已够解释。 写入、交稿和登记操作退出。只保留合法查证。

**应用在相关材料旁补充**

```text
【应用数据 · 本次操作范围】
本次仅讨论《船票》乙修订稿。保留原稿及手改，不交稿、不登记或写入作品。
```

**本次声明。** 沿[本书查阅条件](#samebase)。其中本次关联的 `read_chapter` 保持原样。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n只需要结尾时可选 ending。要整体重写，须从头核齐同一版。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D7"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D7\",\"label\":\"《船票》乙修订稿 · 从乙手改版修订，拟建第七章\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "ending",
              "sources",
              "result"
            ],
            "description": "ending 只读这一版连续正文的结尾。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  }
]
```

**直接回应。** 没有工具调用，不生成工具回执。

后继处理　主创直接谈作品。没有调用，无工具回执。

<a id="cap-11a"></a>

### 11a　还欠一个不同的结尾

作者说“给我两个不同的收法，写完比较一下。”

独立分支。D8 已交，另写一稿的章位和两项依据已经核准。假设本版已满足交前检查条件。 已有第一稿不禁止作者明确要求的另一种写法。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "write_new_prose",
      "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要另写一版时用。续接、修改或重写指定稿时沿原稿处理，未入书的稿也有原件。修订受阻不要改用新建。只讨论就直接回答。\n先对照作者委托和本次位置。取材不改变写作位置。接住前文留下的后果，结合人物此刻的处境和作者最新方向写好这一场。缺关键依据再查，无须先列大纲、做章设计或建目录。\n从本次可写位置中选一处。即使只有一处，也要核对作者要写的是否就是这里。\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n要给作者看就直接交稿。只有自己还要推敲时才内部试写。\n核对回执中的位置、稿件和交付结果。内部试写还没交稿。交稿和发出确认题都还没入书。作者只要看稿时，交出原件即可，不在对话里重抄。结果不明先回查原记录，不重复提交。",
      "parameters": {
        "type": "object",
        "properties": {
          "target": {
            "type": "integer",
            "enum": [
              7
            ],
            "description": "只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）[{\"value\":7,\"label\":\"第一卷《末班船》第七章 · 已有资格独立另写一稿\"}]"
          },
          "chapter_title": {
            "type": "string",
            "minLength": 1,
            "description": "填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。"
          },
          "body": {
            "type": "string",
            "minLength": 1,
            "description": "写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单或稿外解释。"
          },
          "used_materials": {
            "type": "array",
            "items": {
              "type": "string",
              "enum": [
                "M1",
                "M2"
              ]
            },
            "uniqueItems": true,
            "description": "只选实际用到的本次材料短引用，包括影响写法的取舍和留白。没有用到才填 []。只读过、只用来定位的不要选。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第六章末 · 许梨买下船票\"},{\"ref\":\"M2\",\"label\":\"作者取舍 · 第一卷不要揭开代寄人的身份\"}]"
          },
          "purpose": {
            "type": "string",
            "enum": [
              "deliver",
              "draft"
            ],
            "description": "deliver 把稿件交给作者。draft 只在内部试写，不传确认或答后字段。作者说“先写一版给我看”用 deliver。"
          },
          "request_confirmation": {
            "type": "boolean",
            "description": "false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"
          },
          "after_answer": {
            "type": "string",
            "enum": [
              "continue",
              "finish"
            ],
            "description": "答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"
          }
        },
        "required": [
          "target",
          "chapter_title",
          "body",
          "used_materials",
          "purpose"
        ],
        "additionalProperties": false,
        "oneOf": [
          {
            "properties": {
              "purpose": {
                "enum": [
                  "draft"
                ]
              }
            },
            "not": {
              "anyOf": [
                {
                  "required": [
                    "request_confirmation"
                  ]
                },
                {
                  "required": [
                    "after_answer"
                  ]
                }
              ]
            }
          },
          {
            "properties": {
              "purpose": {
                "enum": [
                  "deliver"
                ]
              },
              "request_confirmation": {
                "enum": [
                  false
                ]
              }
            },
            "required": [
              "request_confirmation"
            ],
            "not": {
              "required": [
                "after_answer"
              ]
            }
          },
          {
            "properties": {
              "purpose": {
                "enum": [
                  "deliver"
                ]
              },
              "request_confirmation": {
                "enum": [
                  true
                ]
              }
            },
            "required": [
              "request_confirmation",
              "after_answer"
            ]
          }
        ]
      }
    }
  }
]
```

**一次调用示例**　`write_new_prose`

```json
{
  "target": 7,
  "chapter_title": "船票",
  "body": "许梨把船票压在钥匙底下，往门口退了一步。\n“妈要是问起来，”她说，“说我忘了拿。”",
  "used_materials": [
    "M1",
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "summary": "第一卷《末班船》拟建第七章《船票》另一稿已交稿，作者可读。未发确认题，未入书。",
      "status": "delivered",
      "artifact_type": "prose_fragment",
      "material_kind": "proposal_receipt",
      "artifact_ref": "D9",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O11a",
  "budget_after": null
}
```

后继处理　交付后仍要按原委托比较。若只要看稿，不自动追加确认。 这份稿的交付回执只在必要的交前复核完成并且真实交付后出现，不能由发起调用直接推出。

<a id="cap-11b"></a>

### 11b　作者另要两稿择一确认

作者说“让我从这两版里选一版入书。选完告诉我另一版还在不在。”

两稿都有合格的正式效果，原交付均在，作者未选定具体一份。 只提供两份原件及实际的择一组合。不把普通附稿问题当成正式处置。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "request_delivery_confirmation",
      "description": "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。\n只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。\n核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。\n新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。\n本次新增确认选多份时只能择一，填 confirmation_mode=choose_one。不要借此处理可分别决定的事项。\n择一必须包括这次要选的全部版本。选定一稿不会自动舍弃其余稿。\n同名稿按来源、改动和实际内容分清。阅读时打开的稿件不代表作者已选。\n先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。",
      "parameters": {
        "type": "object",
        "properties": {
          "material_refs": {
            "type": "array",
            "minItems": 1,
            "uniqueItems": true,
            "items": {
              "type": "string",
              "enum": [
                "D8",
                "D9"
              ]
            },
            "description": "选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）[{\"value\":\"D8\",\"label\":\"拟建第七章《船票》第一稿，拟写入该章及首场\"},{\"value\":\"D9\",\"label\":\"拟建第七章《船票》第二稿，拟写入同一章位及首场\"}]"
          },
          "confirmation_mode": {
            "type": "string",
            "enum": [
              "choose_one"
            ],
            "description": "choose_one 用一道题从互斥的几稿中选一稿正式采用。"
          },
          "after_answer": {
            "type": "string",
            "enum": [
              "continue",
              "finish"
            ],
            "description": "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
          }
        },
        "required": [
          "after_answer",
          "material_refs"
        ],
        "additionalProperties": false,
        "oneOf": [
          {
            "required": [
              "material_refs"
            ],
            "properties": {
              "material_refs": {
                "maxItems": 1
              }
            },
            "not": {
              "required": [
                "confirmation_mode"
              ]
            }
          },
          {
            "required": [
              "material_refs",
              "confirmation_mode"
            ],
            "properties": {
              "material_refs": {
                "minItems": 2
              }
            }
          }
        ]
      }
    }
  }
]
```

**一次调用示例**　`request_delivery_confirmation`

```json
{
  "material_refs": [
    "D8",
    "D9"
  ],
  "confirmation_mode": "choose_one",
  "after_answer": "continue"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已为《船票》第一稿和第二稿登记一道择一确认题，已请求等答。未写入作品，未舍弃任何一稿。正在等待《船票》选稿题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q5",
      "question_refs": [
        "Q5"
      ],
      "material_refs": [
        "D8",
        "D9"
      ],
      "confirmation_mode": "choose_one",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [
      {
        "ref": "Q5"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O11b",
  "budget_after": null
}
```

后继处理　等实际答复。未选一方没有因此被舍弃。

<a id="cap-12a"></a>

### 12a　明确采用已经交出的修订稿

作者说“就用乙修订稿定稿，把最后两段读给我。”

D7 的原件、版本、拟建位置和授权原话已唯一核实，未有处置结果。 仅提供已核实的正式对象。不重新发确认题，也不能用对旧稿的认可处理未来新稿。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n只需要结尾时可选 ending。要整体重写，须从头核齐同一版。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D7"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D7\",\"label\":\"《船票》乙修订稿 · 从乙手改版修订，拟建第七章\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "ending",
              "sources",
              "result"
            ],
            "description": "ending 只读这一版连续正文的结尾。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "accept_delivery",
      "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n核清这一项同时会改变的内容。作者只同意其中一部分时，不要采用整份。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D7"
            ],
            "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D7\",\"label\":\"《船票》乙修订稿，已核准。拟建第一卷第七章及首场，写入该稿正文。\"}]"
          }
        },
        "required": [
          "artifact_ref"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

**一次调用示例**　`accept_delivery`

```json
{
  "artifact_ref": "D7"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已正式采用《船票》乙修订稿。已在第一卷第七章的位置建立《船票》及首场并写入正文。",
      "action_status": "adopted",
      "artifact_ref": "D7",
      "decision_ref": "J1",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {
        "kind": "prose",
        "mode": "create",
        "chapter_title": "船票",
        "chapter_seq": 7,
        "structure_effect": "新增第七章及首场"
      }
    },
    "source_refs": [
      {
        "ref": "D7"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O12a",
  "budget_after": null
}
```

后继处理　同稿已采用，原件不再列作待采用目标。先按正式章的实际落点读新正文，再看 12b。

<a id="cap-12b"></a>

### 12b　采用后要看书里现在的文字

作者说“把最后两段读给我。”

采用已成功。已按正式来源接到本版末两段的读取位置，返回 N7，前文仍有未核实的范围。 只传同版下一页标记，不借用未入书稿的段号。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_chapter",
      "description": "读取本书某一章的正式原文、场景顺序和版本。用原文核实人物言行、时间地点和前后因果，或取得本次修改需要的底稿。只读这一章不会把它选成拟写目标。\n已知章节、搜索片段不足以解释上下文，或准备在已有章写首场、追加、改写、排版时使用。作者要改的是尚未入书的交付稿时，读那份交付原件。只问当时怎么构思时，才单独查随稿留存的历史工作设计。\n已知准确全书章号就按章号读。已有读章入口时直接用给出的参数。修订正式章时，在作者最新发言后读准同一版底稿。局部改字读到相应完整段落，章末追加读到末页，整章替换读全同一版。已有空章也要先核对。选位参数不要传给本工具。\nsegments 按原顺序给出正文。只在实际返回的范围内引用。文字、原文分隔和合成的场间分隔要区分。没有引用的片段不能直接指定修改。看到末页不代表前面都读过。author_attributions 是作者对人物归属的纠正，不能把它说成原文已经改了。章纲和历史工作设计只说明曾怎样规划。需要核对正式规划时，沿本章提供的入口查阅。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。",
      "parameters": {
        "type": "object",
        "properties": {
          "chapter_seq": {
            "type": "integer",
            "minimum": 1,
            "description": "当前全书的章序。章序未定时先查目录。不要用卷内大纲的序号代替。"
          },
          "chapter_id": {
            "type": "string",
            "enum": [
              "P3",
              "P6",
              "P7"
            ],
            "description": "使用本次提供的读章参数中的章节编号。若同时传章号，两者必须指向同一章。 本次可选（数据）{\"P3\":\"第三章《黑灯》\",\"P6\":\"第六章《空袋》\",\"P7\":\"第七章《船票》\"}"
          },
          "formatting": {
            "type": "boolean",
            "enum": [
              true
            ],
            "description": "只改排版时填 true，连同原文取得本页可用的换行边界。普通阅读省略。"
          },
          "working_design_only": {
            "type": "boolean",
            "enum": [
              true
            ],
            "description": "只查随入书稿留存的工作设计时填 true。此时只给章节定位，不带正文偏移或排版参数。"
          },
          "cursor": {
            "type": "string",
            "enum": [
              "N7"
            ],
            "description": "只传上次返回的 next_cursor，接着读同一章、同一版和同一种正文视图。无需重填章号、章节编号或排版参数。 本次可选（数据）N7 · 第七章，上一页之后。"
          }
        },
        "additionalProperties": false,
        "oneOf": [
          {
            "anyOf": [
              {
                "required": [
                  "chapter_seq"
                ]
              },
              {
                "required": [
                  "chapter_id"
                ]
              }
            ],
            "allOf": [
              {
                "not": {
                  "required": [
                    "cursor"
                  ]
                }
              },
              {
                "not": {
                  "required": [
                    "formatting",
                    "working_design_only"
                  ]
                }
              }
            ]
          },
          {
            "required": [
              "cursor"
            ],
            "maxProperties": 1
          }
        ]
      }
    }
  }
]
```

**一次调用示例**　`read_chapter`

```json
{
  "cursor": "N7"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_chapter",
      "summary": "已取得第一卷第七章《船票》现行正式正文最后两段。前文尚未核齐。",
      "chapter_id": "P7",
      "chapter_seq": 7,
      "segments": [
        {
          "ref": "t8",
          "kind": "text",
          "text": "许梨把钥匙搁在窗台上。姐姐的影子刚落上窗台，许梨就低下头，去抠钥匙齿里的一点白漆。船笛响了，许禾的手还停在半空。"
        },
        {
          "ref": "b8",
          "kind": "line_break",
          "text": "\n"
        },
        {
          "ref": "t9",
          "kind": "text",
          "text": "船票留在窗台上。许梨已经走了。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "P7"
      }
    ],
    "versions": {
      "P7": "P7v1"
    },
    "coverage": {
      "scope": "第七章末两段",
      "reaches_end": true,
      "more": false
    },
    "omissions": []
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O12b",
  "budget_after": null
}
```

后继处理　按本次实际核到的正式末两段回读。没有下一页也不说明整章已读全。

<a id="cap-13"></a>

### 13　只放开读者的知情范围

作者说“第一卷就可以让读者知道代寄人是谁。许禾仍然不能知道。”

作者发言已绑定。读者原限制 J2 与姐姐的限制分成两项。只改 J2。 原项已读且有资格，只提供本次能改的那一项。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。其中本次关联的 `read_author_decisions` 保持原样。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "revise_author_decisions",
      "description": "按作者这次明确的改口，修订本书已经生效的取舍。只改指定内容，沿用原对象和适用范围，保留其余约定。不会改动正式正文、大纲或人物档案。\n已有决定要换成新决定时用。只试一稿、只改稿件或讨论可能性，不改取舍。新的取舍和暂缓事项的首次定案用新增。只取消旧要求用撤回。要换对象或改变适用范围，不能只改这项的文字。\n一次处理同一条作者发言。对照当前有效原项，一项只列一次。新说法从本次发言选，旧内容从该项当前原话选。保留否定、条件和例外。拿不准时先核对。修订受阻时，不要另建、先撤后建或改投同名对象。\n本次已绑定作者发言（数据）当前委托的主输入\n整项都要换时，replace 填 whole，不传 keep。原本就分开记录的其他取舍不用列。\n本次只提供整项替换。若原项还有别的意思须保留，不要提交。\n未列出的目标先查作者取舍，读全当前有效项后再选。\n先看 summary，再逐项核对 facts 中改了什么、什么仍有效、哪些没办。保留项不算作者新作的决定。结果不明先查原回执。按有效取舍接着完成委托，发现旧文需要衔接时指出具体位置，不自行回改。",
      "parameters": {
        "type": "object",
        "properties": {
          "items": {
            "type": "array",
            "minItems": 1,
            "description": "同一条发言中的修订，一项也放进数组。只列作者明确改变的目标。",
            "items": {
              "type": "object",
              "properties": {
                "target_ref": {
                  "type": "string",
                  "enum": [
                    "J2"
                  ],
                  "description": "选要改的当前有效取舍。对象和范围沿用原项。本次可选取舍（数据）[{\"value\":\"J2\",\"label\":\"全书 · 第一卷不要让读者知道代寄人是谁。\"}]"
                },
                "statement": {
                  "type": "object",
                  "description": "选本次作者发言中能说明新决定的连续原话。",
                  "properties": {
                    "quote": {
                      "type": "string",
                      "minLength": 1,
                      "description": "原样选取，保留所指、否定、条件和例外，不改写、不拼接。"
                    },
                    "occurrence": {
                      "type": "integer",
                      "minimum": 1,
                      "description": "引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"
                    }
                  },
                  "required": [
                    "quote"
                  ],
                  "additionalProperties": false
                },
                "replace": {
                  "type": "string",
                  "enum": [
                    "whole"
                  ],
                  "description": "whole 表示这条原决定整体被替代。"
                }
              },
              "required": [
                "target_ref",
                "statement",
                "replace"
              ],
              "additionalProperties": false
            }
          }
        },
        "required": [
          "items"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

**一次调用示例**　`revise_author_decisions`

```json
{
  "items": [
    {
      "target_ref": "J2",
      "replace": "whole",
      "statement": {
        "quote": "第一卷就可以让读者知道代寄人是谁。"
      }
    }
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "已修订1项。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J2",
          "previous_ref": "J2v1",
          "revision_ref": "J2v2",
          "statement": "第一卷就可以让读者知道代寄人是谁。",
          "scope": {
            "kind": "work"
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "J2",
        "material_version": "J2v2"
      }
    ],
    "versions": {
      "decisions": "B1"
    },
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O13",
  "budget_after": null
}
```

后继处理　按 J2 的新版本继续。姐姐的限制未撤回，正式正文和规划尚未改变。

<a id="cap-14"></a>

### 14　断线后只查实际处置

作者说“刚才到底定稿了吗？”

D7 来路已核，操作结果尚未核实。当前不能再次办理同一项。 只给处置查法，不生成一份虚构的超时回执。

**应用在相关材料旁补充**

```text
【应用数据 · 本次操作范围】
尚未核实这份稿的实际处置。先查原回执和正式内容，不要重交或重做决定。
```

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n只需要结尾时可选 ending。要整体重写，须从头核齐同一版。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D7"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D7\",\"label\":\"《船票》乙修订稿 · 从乙手改版修订，交付时拟建第七章，结果待核\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "ending",
              "sources",
              "result"
            ],
            "description": "ending 只读这一版连续正文的结尾。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  }
]
```

**一次调用示例**　`read_delivery`

```json
{
  "artifact_ref": "D7",
  "view": "result"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "已按《船票》乙修订稿写入第一卷第七章。要核现在的内容请查正式作品。",
      "artifact_ref": "D7",
      "view": "result",
      "decision_state": "accepted",
      "effect": {
        "kind": "prose",
        "chapter_seq": 7,
        "chapter_title": "船票",
        "mode": "create"
      }
    },
    "source_refs": [
      {
        "ref": "D7"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O14",
  "budget_after": null
}
```

后继处理　有凭据后说明实际结果。原事务不重复执行。

<a id="cap-15a"></a>

### 15a　同书新会话，只有题名

作者说“找找昨晚的《船票》，我还是喜欢原来那版。”

原会话的选段、问题动作和授权都不沿用。允许按本书交付查找。 新会话没有自动带入旧版写权。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。其中本次关联的 `search_deliveries` 保持原样。不另增声明。

**一次调用示例**　`search_deliveries`

```json
{
  "query": "船票"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到2份交付稿。按各份线索辨认，不按列表位置选稿。有同名或片段相同的稿件。请对照交付时间、目标和修订来源，必要时分别读原件。本次条件下可核实的命中已返回完。要核对稿件内容、手改或实际处置，用 read_delivery 读取所选原件。",
      "material_kind": "delivery_search",
      "query": "船票",
      "matches": [
        {
          "artifact_ref": "D1",
          "title": "船票",
          "artifact_type": "prose_fragment",
          "draft_number": 1,
          "source": "昨晚的对话",
          "source_delivered_at": "2026-12-28T19:10:00+08:00",
          "target": "拟建第七章",
          "match_in": "题名",
          "snippet": "船票"
        },
        {
          "artifact_ref": "D2",
          "title": "船票",
          "artifact_type": "prose_fragment",
          "draft_number": 2,
          "source": "昨晚的对话",
          "source_delivered_at": "2026-12-28T20:10:00+08:00",
          "target": "拟建第七章",
          "match_in": "题名",
          "snippet": "船票"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "D1"
      },
      {
        "ref": "D2"
      }
    ],
    "versions": {},
    "coverage": {
      "scope": "本书交付稿，题名或可见内容含“船票”",
      "returned": 2,
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O15a",
  "budget_after": null
}
```

后继处理　查到两份可辨原件。只凭偏好不选定其中一份，更不回滚正式章。

<a id="cap-15b"></a>

### 15b　另一本同名书，没有可复用原件

作者说“找昨晚的《船票》。”

另一同名作品，只在本书查找。旧书的参考资料、章节与人物引用一律退出。 旧书的可选原件和授权一并退出。

**无独立的第五维附加消息。**

**本次声明。** 用[换书条件](#altbase)。其中本次关联的 `search_deliveries` 保持原样。不另增声明。

**一次调用示例**　`search_deliveries`

```json
{
  "query": "船票"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "当前作品的本次查找未命中，不能据此断定没有这份稿。",
      "material_kind": "delivery_search",
      "query": "船票",
      "matches": []
    },
    "source_refs": [],
    "versions": {},
    "coverage": {
      "scope": "当前作品，题名和可检索内容",
      "returned": 0,
      "more": false
    },
    "omissions": []
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O15b",
  "budget_after": null
}
```

后继处理　可沿当前作品换一条有依据的线索。不泄露另一作品的稿名和记录。

<a id="cap-16"></a>

### 16　操作在执行前失去版本依据

作者说“沿乙的手改版，只替换选段。”

请求发出时原选段合格，执行时该版本已失去资格。 声明中有这个动作，执行时仍要核真实版本。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_delivery",
      "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n已标明作者所指版本的稿件，直接按该引用读。别把手改前的原文当成这次底稿。\n选 selection 核对作者圈定的原字。看到邻文也不能扩大修改范围。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
      "parameters": {
        "type": "object",
        "properties": {
          "artifact_ref": {
            "type": "string",
            "enum": [
              "D2"
            ],
            "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D2\",\"label\":\"拟建第七章《船票》乙稿 · 已绑定作者发来的手改版及选区\"}]"
          },
          "view": {
            "type": "string",
            "enum": [
              "selection",
              "sources",
              "result"
            ],
            "description": "selection 读本次已提交的选段及允许查看的邻文。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
          }
        },
        "additionalProperties": false,
        "required": [
          "artifact_ref"
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "revise_prose",
      "description": "按作者要求替换本次圈定的文字。保留选区外的原文和手改。只读到的其他问题可在交稿后指出，不要替作者扩大范围。\n只改作者圈定的这一段。body 写整个选区改后的文字，不抄选区外原文，不另选底稿或位置。选区（数据）{\"label\":\"拟建第七章《船票》乙稿 · 作者手改版\",\"selected_text\":\"她抬头看了姐姐一眼。\"}\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
      "parameters": {
        "type": "object",
        "properties": {
          "body": {
            "type": "string",
            "description": "只写选区替换后的全部文字，保留所需换行。",
            "minLength": 1
          },
          "used_materials": {
            "type": "array",
            "items": {
              "type": "string"
            },
            "maxItems": 0,
            "description": "本次没有可选取材，未另取材填 []。选区底稿由应用核对。"
          },
          "purpose": {
            "type": "string",
            "enum": [
              "deliver"
            ],
            "description": "本次只可交给作者，填 deliver。"
          },
          "request_confirmation": {
            "type": "boolean",
            "enum": [
              false
            ],
            "description": "本次交稿只能填 false，不传 after_answer。"
          }
        },
        "required": [
          "body",
          "used_materials",
          "purpose",
          "request_confirmation"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

**一次调用示例**　`revise_prose`

```json
{
  "body": "姐姐的影子刚落上窗台，许梨就低下头，去抠钥匙齿里的一点白漆。",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "revise_prose",
      "summary": "无法核实《船票》乙稿手改版仍适用。请读回指定原件，核实范围后再改。不要套用其他版本的片段引用。",
      "error_code": "stale_candidate_base"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "error_code": "unavailable",
  "message": "无法核实《船票》乙稿手改版仍适用。请读回指定原件，核实范围后再改。不要套用其他版本的片段引用。",
  "retryable": false,
  "observation_ref": "O16",
  "budget_after": null
}
```

后继处理　退出旧选区的修改资格。若仍能回查，沿 25B 核准原件。不能把错误理解为原文一定发生了变化。

<a id="cap-17"></a>

### 17　严格选段时误传改题字段

作者说“只改圈住的一句。”

同一版选段已绑定，不能同时改标题。此处分支特意演示一次未执行的错误调用。 错误示例，不争取扩大范围。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "revise_prose",
      "description": "按作者要求替换本次圈定的文字。保留选区外的原文和手改。只读到的其他问题可在交稿后指出，不要替作者扩大范围。\n只改作者圈定的这一段。body 写整个选区改后的文字，不抄选区外原文，不另选底稿或位置。选区（数据）{\"label\":\"拟建第七章《船票》乙稿 · 作者手改版\",\"selected_text\":\"她抬头看了姐姐一眼。\"}\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
      "parameters": {
        "type": "object",
        "properties": {
          "body": {
            "type": "string",
            "description": "只写选区替换后的全部文字，保留所需换行。",
            "minLength": 1
          },
          "used_materials": {
            "type": "array",
            "items": {
              "type": "string"
            },
            "maxItems": 0,
            "description": "本次没有可选取材，未另取材填 []。选区底稿由应用核对。"
          },
          "purpose": {
            "type": "string",
            "enum": [
              "deliver"
            ],
            "description": "本次只可交给作者，填 deliver。"
          },
          "request_confirmation": {
            "type": "boolean",
            "enum": [
              false
            ],
            "description": "本次交稿只能填 false，不传 after_answer。"
          }
        },
        "required": [
          "body",
          "used_materials",
          "purpose",
          "request_confirmation"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

**故意越界的反例，不能执行**　`revise_prose`

```json
{
  "body": "姐姐的影子刚落上窗台，许梨就低下头，去抠钥匙齿里的一点白漆。",
  "chapter_title": "退潮",
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": false,
  "data": {
    "type": "observation",
    "status": "unavailable",
    "content": {
      "tool": "revise_prose",
      "summary": "本次只允许替换作者选中的内容。请只交选区的新文字，不能同时改题、改别处或补结尾。",
      "error_code": "invalid_tool_arguments",
      "errors": [
        {
          "path": [
            "chapter_title"
          ],
          "rule": "additionalProperties"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "error_code": "unavailable",
  "message": "本次只允许替换作者选中的内容。请只交选区的新文字，不能同时改题、改别处或补结尾。",
  "retryable": false,
  "observation_ref": "O17",
  "budget_after": null
}
```

后继处理　没有交出新稿。保留原选段和合法组合，不将越界字段当成作者新委托。

<a id="cap-18"></a>

### 18　正文已留存，只补交付选择

作者说“先把第七章给我看看。”

原文与拟建位置仍可核实。本次只补正原调用漏填的交付选择。 沿已定补正分支。禁止另换位置或重传原文。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "write_new_prose",
      "description": "本次只补正尚未交付的原调用，按回执列明的字段修正。不换目标，不重传正文。按回执核对是否已试写、已交稿或已发题。交稿不等于入书。结果不明先回查原记录，不重复提交。",
      "parameters": {
        "type": "object",
        "properties": {
          "correction_of": {
            "type": "string",
            "enum": [
              "Fix7"
            ],
            "description": "选失败回执给出的 correction_ref，只补该回执列明的字段。不要重传正文或换位置。本次可补正项（数据）[{\"ref\":\"Fix7\",\"label\":\"第七章《船票》· 只补 request_confirmation\"}]"
          },
          "request_confirmation": {
            "type": "boolean",
            "enum": [
              false
            ],
            "description": "本次交稿只能填 false，不传 after_answer。"
          }
        },
        "required": [
          "correction_of",
          "request_confirmation"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

**一次调用示例**　`write_new_prose`

```json
{
  "correction_of": "Fix7",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D5",
      "position": "第一卷《末班船》拟建第七章《船票》",
      "production_write_performed": false,
      "summary": "第一卷《末班船》拟建第七章《船票》已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O18",
  "budget_after": null
}
```

后继处理　按实际交付结果收束，不重复提交旧调用。

<a id="cap-19"></a>

### 19　稿已交出，只缺确认题

作者说“把第七章乙修订稿交给我，再让我决定要不要入书。选完告诉我结果。”

D7 已交付，但尚未建立确认题。原件符合正式确认条件。 只有原确认未办且确实需要作者选择时才提供。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "request_delivery_confirmation",
      "description": "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。\n只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。\n核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。\n原稿已经交付，仍需确认时只补这次确认，不要重交。\n新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。\n先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。",
      "parameters": {
        "type": "object",
        "properties": {
          "material_refs": {
            "type": "array",
            "minItems": 1,
            "uniqueItems": true,
            "items": {
              "type": "string",
              "enum": [
                "D7"
              ]
            },
            "description": "选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）[{\"value\":\"D7\",\"label\":\"《船票》乙修订稿，拟建第一卷第七章及首场\"}]",
            "maxItems": 1
          },
          "after_answer": {
            "type": "string",
            "enum": [
              "continue",
              "finish"
            ],
            "description": "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
          }
        },
        "required": [
          "after_answer",
          "material_refs"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

**一次调用示例**　`request_delivery_confirmation`

```json
{
  "material_refs": [
    "D7"
  ],
  "after_answer": "continue"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已为《船票》乙修订稿登记确认题，正在等作者决定。未写入作品。",
      "status": "open",
      "question_ref": "Q2",
      "question_refs": [
        "Q2"
      ],
      "material_refs": [
        "D7"
      ],
      "confirmation_mode": "each",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [
      {
        "ref": "Q2"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O19",
  "budget_after": null
}
```

后继处理　在作者实际答复前不写入，不重复交稿。

<a id="cap-20"></a>

### 20　新稿已经被作者直接点选采用

作者说“定稿后给我看看书里怎么写的。”

真实题内点选已办理。采用效果由原回执证明，手头已经有准确的回读目标。 已办原件不再作为待采用选项，保留正式读章入口。

**无独立的第五维附加消息。**

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_chapter",
      "description": "读取本书某一章的正式原文、场景顺序和版本。用原文核实人物言行、时间地点和前后因果，或取得本次修改需要的底稿。只读这一章不会把它选成拟写目标。\n已知章节、搜索片段不足以解释上下文，或准备在已有章写首场、追加、改写、排版时使用。作者要改的是尚未入书的交付稿时，读那份交付原件。只问当时怎么构思时，才单独查随稿留存的历史工作设计。\n已知准确全书章号就按章号读。已有读章入口时直接用给出的参数。修订正式章时，在作者最新发言后读准同一版底稿。局部改字读到相应完整段落，章末追加读到末页，整章替换读全同一版。已有空章也要先核对。选位参数不要传给本工具。\nsegments 按原顺序给出正文。只在实际返回的范围内引用。文字、原文分隔和合成的场间分隔要区分。没有引用的片段不能直接指定修改。看到末页不代表前面都读过。author_attributions 是作者对人物归属的纠正，不能把它说成原文已经改了。章纲和历史工作设计只说明曾怎样规划。需要核对正式规划时，沿本章提供的入口查阅。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。",
      "parameters": {
        "type": "object",
        "properties": {
          "chapter_seq": {
            "type": "integer",
            "minimum": 1,
            "description": "当前全书的章序。章序未定时先查目录。不要用卷内大纲的序号代替。"
          },
          "chapter_id": {
            "type": "string",
            "enum": [
              "P3",
              "P6",
              "P7"
            ],
            "description": "使用本次提供的读章参数中的章节编号。若同时传章号，两者必须指向同一章。 本次可选（数据）{\"P3\":\"第三章《黑灯》\",\"P6\":\"第六章《空袋》\",\"P7\":\"第七章《船票》\"}"
          },
          "formatting": {
            "type": "boolean",
            "enum": [
              true
            ],
            "description": "只改排版时填 true，连同原文取得本页可用的换行边界。普通阅读省略。"
          },
          "working_design_only": {
            "type": "boolean",
            "enum": [
              true
            ],
            "description": "只查随入书稿留存的工作设计时填 true。此时只给章节定位，不带正文偏移或排版参数。"
          }
        },
        "additionalProperties": false,
        "oneOf": [
          {
            "anyOf": [
              {
                "required": [
                  "chapter_seq"
                ]
              },
              {
                "required": [
                  "chapter_id"
                ]
              }
            ],
            "allOf": [
              {
                "not": {
                  "required": [
                    "cursor"
                  ]
                }
              },
              {
                "not": {
                  "required": [
                    "formatting",
                    "working_design_only"
                  ]
                }
              }
            ]
          }
        ]
      }
    }
  }
]
```

**一次调用示例**　`read_chapter`

```json
{
  "chapter_seq": 7
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_chapter",
      "summary": "已读取正式第七章开头。还有后文。",
      "chapter_seq": 7,
      "chapter_id": "P7",
      "segments": [
        {
          "ref": "t1",
          "kind": "text",
          "text": "离开船还有一刻钟，许禾去拉邮局的卷帘门。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "P7"
      }
    ],
    "versions": {
      "P7": "P7v1"
    },
    "coverage": {
      "scope": "第七章开头",
      "more": true,
      "reaches_end": false
    },
    "omissions": [],
    "next_cursor": "N7"
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O20",
  "budget_after": null
}
```

后继处理　读到开头，沿 N7 续读。若本次需读的是末两段，核对实际覆盖后再引用。

<a id="cap-21"></a>

### 21　已读普通全文，缺分段位置

作者说“只调第七章对白的分段，别改字句。”

本次已取得正式章普通正文，尚无可选换行边界。 只补条件句。18D 不因读过普通正文自动取得分段位置。

**应用在相关材料旁补充**

```text
【应用数据 · 本次操作范围】
已经取得正文。要调分段还需用 read_chapter 的 formatting=true 取得相关页的换行位置。
```

**本次声明。** 沿[本书查阅条件](#samebase)。以下同名项整体替换，其余新增。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_chapter",
      "description": "读取本书某一章的正式原文、场景顺序和版本。用原文核实人物言行、时间地点和前后因果，或取得本次修改需要的底稿。只读这一章不会把它选成拟写目标。\n已知章节、搜索片段不足以解释上下文，或准备在已有章写首场、追加、改写、排版时使用。作者要改的是尚未入书的交付稿时，读那份交付原件。只问当时怎么构思时，才单独查随稿留存的历史工作设计。\n已知准确全书章号就按章号读。已有读章入口时直接用给出的参数。修订正式章时，在作者最新发言后读准同一版底稿。局部改字读到相应完整段落，章末追加读到末页，整章替换读全同一版。已有空章也要先核对。选位参数不要传给本工具。\nsegments 按原顺序给出正文。只在实际返回的范围内引用。文字、原文分隔和合成的场间分隔要区分。没有引用的片段不能直接指定修改。看到末页不代表前面都读过。author_attributions 是作者对人物归属的纠正，不能把它说成原文已经改了。章纲和历史工作设计只说明曾怎样规划。需要核对正式规划时，沿本章提供的入口查阅。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。",
      "parameters": {
        "type": "object",
        "properties": {
          "chapter_seq": {
            "type": "integer",
            "minimum": 1,
            "description": "当前全书的章序。章序未定时先查目录。不要用卷内大纲的序号代替。"
          },
          "chapter_id": {
            "type": "string",
            "enum": [
              "P3",
              "P6",
              "P7"
            ],
            "description": "使用本次提供的读章参数中的章节编号。若同时传章号，两者必须指向同一章。 本次可选（数据）{\"P3\":\"第三章《黑灯》\",\"P6\":\"第六章《空袋》\",\"P7\":\"第七章《船票》\"}"
          },
          "formatting": {
            "type": "boolean",
            "enum": [
              true
            ],
            "description": "只改排版时填 true，连同原文取得本页可用的换行边界。普通阅读省略。"
          },
          "working_design_only": {
            "type": "boolean",
            "enum": [
              true
            ],
            "description": "只查随入书稿留存的工作设计时填 true。此时只给章节定位，不带正文偏移或排版参数。"
          }
        },
        "additionalProperties": false,
        "oneOf": [
          {
            "anyOf": [
              {
                "required": [
                  "chapter_seq"
                ]
              },
              {
                "required": [
                  "chapter_id"
                ]
              }
            ],
            "allOf": [
              {
                "not": {
                  "required": [
                    "cursor"
                  ]
                }
              },
              {
                "not": {
                  "required": [
                    "formatting",
                    "working_design_only"
                  ]
                }
              }
            ]
          }
        ]
      }
    }
  }
]
```

**一次调用示例**　`read_chapter`

```json
{
  "chapter_seq": 7,
  "formatting": true
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_chapter",
      "summary": "本页有可选的换行位置。还需读后页核齐正文。",
      "chapter_seq": 7,
      "chapter_id": "P7",
      "segments": [
        {
          "ref": "t1",
          "kind": "text",
          "text": "“船来了。”许梨没动。"
        }
      ],
      "formatting_boundaries": [
        {
          "boundary_id": "B1",
          "left": "“船来了。”",
          "right": "许梨没动。",
          "current_lines": 0
        }
      ]
    },
    "source_refs": [
      {
        "ref": "P7"
      }
    ],
    "versions": {
      "P7": "P7v1"
    },
    "coverage": {
      "scope": "第一段",
      "more": true
    },
    "omissions": [],
    "next_cursor": "NF"
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O21",
  "budget_after": null
}
```

后继处理　取得同版完整正文和实际位置后再给 18D，不能整体替换绕过分段。

<a id="catalog"></a>

## 六、七组定稿工具在具体条件下的完整声明、实参和反馈

每项各取一个独立条件，不能横向拼成一次请求。本页展示 63 项已有指令，序号 T01–T63 只供本页跳转，具体业务编号以链接为准。第四组的分析与统筹用既有阅读、依据和主创判断完成，15、16 没有另加两个工具。现役 15 的替代及退役条件沿原契约。后台另见实际请求对照。

**怎样阅读。** 已有定稿正文沿原契约。T01–T35 将已定说明、共用指令和字段表按给定的对象、选项与形状组装，明确的字段约束和虚构结果组合属于定稿的场景示例。T36–T63 复用原设计中的完整声明及相应示例，投影成相同的 Chat 形式。20 使用原例的默认合查及其相应结果。角色、分页和材料的短引用只在各自例子中有效，不能跨例复用。每个工具未命中的其他条件继续以原契约为准。这里不新增产品注册表、生产配置或另一套指令来源。

**导航**

- 第一组　[01 查阅作品方向与规划](#tool-1) · [02 提交作品概况稿](#tool-2) · [03A 全书大纲](#tool-3) · [03B 卷纲](#tool-4) · [03C 章纲](#tool-5) · [04 准备单章工作设计](#tool-6)
- 第二组　[05 查阅作品结构](#tool-7) · [06 检索正式正文](#tool-8) · [07 阅读正式章节](#tool-9) · [08 回查当前会话](#tool-10)
- 第三组　[09A 查找人物](#tool-11) · [09B 查阅人物长期资料](#tool-12) · [09C 查阅人物经历](#tool-13) · [09D 查阅人物关系](#tool-14) · [09E 查阅人物动态状态](#tool-15) · [09F 查阅人物认知与信息差](#tool-16) · [10A 提交新人物资料稿](#tool-17) · [10B 提交已有角色资料稿](#tool-18) · [10C-1 提交新关系稿](#tool-19) · [10C-2 提交关系纠正稿](#tool-20) · [10C-3 提交关系演变稿](#tool-21) · [13 整理一处人物言行](#tool-22) · [14A 撤下 AI 的一处错误归属](#tool-23) · [14B 按作者原话纠正一处归属](#tool-24) · [14C 更正一处 AI 言行概括](#tool-25) · [09G 查阅世界规则](#tool-26) · [11A 提交新增世界规则稿](#tool-27) · [11B 提交世界规则替换稿](#tool-28) · [09H 查阅全书写作要求](#tool-29) · [11C 提交新增全书风格规则稿](#tool-30) · [11D 提交新增全书创作约束稿](#tool-31) · [09I 查阅关键剧情事实](#tool-32) · [09J 查阅伏笔与悬念](#tool-33) · [12A 提交新增关键剧情事实稿](#tool-34) · [12B 提交新增伏笔稿](#tool-35) · [时间整理 整理一条时间关系](#tool-36) · [时间更正 更正一条 AI 时间解释](#tool-37) · [时间撤下 撤下一条 AI 错误关联](#tool-38) · [时间纠正 落实作者对一条时间解释的纠正](#tool-39) · [写作修订 提交指定写作要求修订稿](#tool-61) · [事实修订 提交指定关键剧情事实修订稿](#tool-62) · [伏笔修订 提交指定伏笔与悬念修订稿](#tool-63)
- 第五组　[17 独立起稿](#tool-40) · [18A 末尾续写](#tool-41) · [18B 局部修订](#tool-42) · [18C 整体重写](#tool-43) · [18D 只调分段](#tool-44) · [19 独立目录提案](#tool-45)
- 第六组　[20 查阅作者取舍](#tool-46) · [21A 新增作者取舍](#tool-47) · [21B 修订作者取舍](#tool-48) · [21C 撤回作者取舍](#tool-49) · [22A 记录暂缓事项](#tool-50) · [22B 撤下暂缓事项](#tool-51) · [22C 调整暂缓事项的再谈时机](#tool-52) · [23A 提出创作问题](#tool-53) · [23B 请求正式确认](#tool-54) · [24 处理已有未决问题](#tool-55)
- 第七组　[25A 查找交付稿](#tool-56) · [25B 查阅指定稿件](#tool-57) · [26 原样登记作者内容](#tool-58) · [27A 正式采用指定稿](#tool-59) · [27B 舍弃指定未采用稿](#tool-60)

<a id="tool-1"></a>

### T01　01 查阅作品方向与规划

[01 查阅作品方向与规划](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1344)

本例条件　核实全书规划

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_work_plan",
    "description": "查阅本书当前已保存的作品概况和正式叙事规划。用它核实这本书要写什么、已有大纲怎样安排，以及某卷、某章或某场原来准备怎样写。\n当前材料缺少所需的正式规划，或你需要核实它是否仍然有效时使用。已有完整且有效的内容就直接用。查已经发生的剧情要读正式正文，查作者尚未定稿的方案要读交付原件。\n每次查一个对象。知道要查什么就直接读取。找不到具体规划时先查规划索引，再按返回的对象读取。内容不完整时沿续读标记接着读。目录位置、计划和正式正文分别理解。\ncomplete 表示本次目标已读全。读全索引只说明看到了全部入口。partial 表示只读了一部分，按 next_cursor 续读。absent 表示已核实该目标尚无正式内容。读不到或版本已变时按回执重新定位，不能当成没有。规划里写过的情节仍须核对正文是否已经发生。\n先看本次结果和实际对象。not_done 表示未办成，按回执指出的原因和下一步补读、改正或停止。unknown 表示尚不能确定结果，先核实原记录，不重复提交。缺少依据不能假装已经读取，旧版本失效不能换个对象继续。",
    "parameters": {
      "type": "object",
      "properties": {
        "target": {
          "type": "string",
          "enum": [
            "profile",
            "book",
            "index",
            "V1"
          ],
          "description": "profile 查作品定位和简介，book 查正式全书大纲，index 查有哪些规划。查具体卷、章、场景或节点时，选本次提供的规划引用。 本次可选（数据）{\"V1\":\"第一卷《末班船》卷纲\"}"
        }
      },
      "required": [
        "target"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "target": "book"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_work_plan",
      "summary": "本次目标已读全。原规划没有写明最终揭示节点。",
      "status": "complete",
      "target": "book",
      "story_arc": "许禾送信寻人，找出父亲最后一封信的来路。",
      "revelation_order": [
        {
          "ref": "N1",
          "content": "先让读者看见两种笔迹。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "book"
      }
    ],
    "versions": {
      "book": "v1"
    },
    "coverage": {
      "scope": "指定材料",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O11",
  "budget_after": null
}
```

</details>

<a id="tool-2"></a>

### T02　02 提交作品概况稿

[02 提交作品概况稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1377)

本例条件　只改读者简介

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_work_profile",
    "description": "给作者一份作品概况的新稿或修改稿。用它表达这本书写什么、为谁写、独特之处在哪里，以及希望呈现怎样的阅读感受。\n作者要看一版定位、简介或其他概况内容时使用。只想讨论就直接讨论。要安排具体剧情和揭示顺序时交大纲稿。作者要求逐字保存提供的文字时走原文保真入口。\n只提交这次要新增或修改的内容。修订已有稿件时先读准作者所指版本，保留手改和未涉及的内容。没定的项目留空不传，不为填齐字段编造卷数、篇幅、读者或结局。作者只要简介时，只写读者应该看到的简介。\ndelivered 表示概况稿已交给作者，核对稿件引用和实际变动项目。reused 表示已有同一份交付。no_change 表示没有形成新变更。以上都不能证明正式概况已经更新。作者只要看稿时，到这里即可。\n作者只想看稿，交付即可。确实需要作者确认时，针对已经交付的原件发起确认。已有确认问题或明确决定时不要重复询问。正式处置以另行核实的实际回执为准。\n先看本次结果和实际对象。not_done 表示未办成，按回执指出的原因和下一步补读、改正或停止。unknown 表示尚不能确定结果，先核实原记录，不重复提交。缺少依据不能假装已经读取，旧版本失效不能换个对象继续。\n本次目标（数据）本书作品概况。",
    "parameters": {
      "type": "object",
      "properties": {
        "changes": {
          "type": "object",
          "properties": {
            "title": {
              "type": "string",
              "minLength": 1,
              "description": "作品名称。"
            },
            "genre": {
              "type": "string",
              "minLength": 1,
              "description": "作品题材或类型。"
            },
            "core_selling_point": {
              "type": "string",
              "minLength": 1,
              "description": "这本书最吸引读者、区别于同类作品的地方。"
            },
            "premise": {
              "type": "string",
              "minLength": 1,
              "description": "故事赖以成立的初始处境或设想。"
            },
            "theme": {
              "type": "string",
              "minLength": 1,
              "description": "作品希望探讨的核心问题。"
            },
            "main_goal": {
              "type": "string",
              "minLength": 1,
              "description": "全书希望把人物或故事带向怎样的变化。"
            },
            "target_reader": {
              "type": "string",
              "minLength": 1,
              "description": "作品主要写给哪些读者。"
            },
            "tone_preference": {
              "type": "string",
              "minLength": 1,
              "description": "希望读者感受到的整体气质与情绪。"
            },
            "style_summary": {
              "type": "string",
              "minLength": 1,
              "description": "叙述声音、语言和节奏的总体特点。具体写作规则另行处理。"
            },
            "reader_blurb": {
              "type": "string",
              "minLength": 1,
              "description": "面向读者的作品简介，按作者要求把握透露程度。"
            },
            "tags": {
              "type": "string",
              "minLength": 1,
              "description": "便于介绍和归类的标签文字。"
            },
            "serial_form": {
              "type": "string",
              "minLength": 1,
              "description": "连载或发布形式，不能用平台名称代替。"
            },
            "planned_volumes": {
              "type": "integer",
              "minimum": 1,
              "description": "有明确依据的预计卷数。"
            },
            "target_length": {
              "type": "integer",
              "minimum": 1,
              "description": "以字为单位的全书目标篇幅，不作为单章要求。"
            }
          },
          "additionalProperties": false,
          "minProperties": 1,
          "description": "只填本次提议变动的项目。省略的项目保留原样。不要传空串、空值或“待定”占位。"
        }
      },
      "required": [
        "changes"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "changes": {
    "reader_blurb": "一封盖错日子的信，把许禾带回了即将封航的岛。"
  }
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_work_profile",
      "summary": "已交付作品简介稿，其他概况未改，尚未正式生效。",
      "status": "delivered",
      "artifact_ref": "D2",
      "title": "《落潮邮局》简介",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O12",
  "budget_after": null
}
```

</details>

<a id="tool-3"></a>

### T03　03A 全书大纲

[03A 全书大纲](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1440)

本例条件　已核全书规划目标，首次拟稿

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_book_outline",
    "description": "为作者拟订或修订整本小说的叙事大纲。写清故事从哪里开始，什么矛盾推动人物作出选择，这些选择如何改变局面，故事可能走向哪里。\n作者要看全书简纲、详纲、主线、关键转折、全书揭示顺序或结局安排时使用。只谈想法就直接讨论。面向读者的简介交概况稿。只改一卷或一章时，交对应层级的规划稿。\n先把握作者已定的方向、不能改变的条件和有意留白。简纲可以只写一段主线。详纲按需补充冲突、关键事件和信息揭示。区分事件发生的先后与读者知道真相的先后。作者没定结局且没有委托代拟时，保留开放处。改稿只交变化的部分。\n交付后核对全书大纲稿和实际变更项。提出新的结局不会自动改动原有卷章安排。若发现下级规划需要衔接，指出具体影响，按作者委托处理。不能把规划中的事件当成已写正文。\n只处理当前作品。需要选择目标时，只用本次提供的引用。修订前读全要改的那份规划的同一版本，保留作者手改和未涉及的内容。仅有同名稿、相似标题或上一次的编号时，先查原件。仍不能确定作者指哪一份时再问。未改字段省略，只有作者明确要求且本次允许时才用 null 清除可选内容。\ndelivered 表示已交出一份规划稿，reused 表示沿用已有原件，no_change 表示没有新增变更。三者都不能代替正式采用的回执。\n作者只想看稿，交付即可。确实需要作者确认时，针对已经交付的原件发起确认。已有确认问题或明确决定时不要重复询问。正式处置以另行核实的实际回执为准。\n先看本次结果和实际对象。not_done 表示未办成，按回执指出的原因和下一步补读、改正或停止。unknown 表示尚不能确定结果，先核实原记录，不重复提交。缺少依据不能假装已经读取，旧版本失效不能换个对象继续。\n本次已绑定（数据）本书全书大纲首稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "changes": {
          "type": "object",
          "properties": {
            "story_arc": {
              "type": "string",
              "minLength": 1,
              "description": "从起点到预期落点的主线走向，串起主要选择和后果。"
            },
            "core_conflict": {
              "type": "string",
              "minLength": 1,
              "description": "谁想得到什么，什么持续阻碍他们，为什么无法轻易绕过。"
            },
            "ending": {
              "type": "string",
              "minLength": 1,
              "description": "结局意向及人物为此付出的代价。没有需要提交的结局时省略。"
            },
            "plot_points": {
              "type": "array",
              "minItems": 1,
              "items": {
                "type": "object",
                "properties": {
                  "add": {
                    "type": "object",
                    "properties": {
                      "content": {
                        "type": "string",
                        "minLength": 1
                      }
                    },
                    "required": [
                      "content"
                    ],
                    "additionalProperties": false,
                    "description": "新增一个节点。剧情或揭示节点填写非空 content，新增场景填写 title 和有用的场景内容。"
                  }
                },
                "required": [
                  "add"
                ],
                "additionalProperties": false
              },
              "description": "依故事进程安排改变局势的关键事件。每个节点的 content 写事件和后果。"
            },
            "revelation_order": {
              "type": "array",
              "minItems": 1,
              "items": {
                "type": "object",
                "properties": {
                  "add": {
                    "type": "object",
                    "properties": {
                      "content": {
                        "type": "string",
                        "minLength": 1
                      }
                    },
                    "required": [
                      "content"
                    ],
                    "additionalProperties": false,
                    "description": "新增一个节点。剧情或揭示节点填写非空 content，新增场景填写 title 和有用的场景内容。"
                  }
                },
                "required": [
                  "add"
                ],
                "additionalProperties": false
              },
              "description": "按揭示顺序说明何时让谁知道什么、读者能看出多少。每项用 content 表达。"
            }
          },
          "additionalProperties": false,
          "minProperties": 1,
          "description": "只提交全书层面的安排，不夹带作品简介、分章表、目录操作或正文。"
        }
      },
      "required": [
        "changes"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "changes": {
    "story_arc": "许禾挨家送出旧信，直到有人把当年的邮袋还给她。",
    "core_conflict": "查明真相会毁掉妹妹离岛的机会。"
  }
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_book_outline",
      "summary": "全书大纲稿已交付，未改变卷纲、章纲和正文。",
      "status": "delivered",
      "artifact_ref": "D3",
      "title": "全书大纲稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O13",
  "budget_after": null
}
```

</details>

<a id="tool-4"></a>

### T04　03B 卷纲

[03B 卷纲](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1478)

本例条件　在两个已核卷蓝图中选一卷

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_volume_outline",
    "description": "为作者拟订或修订一卷的叙事安排。说明这一卷承接了什么、要把故事推进到哪里、人物经历什么变化，或把这些内容分配到具体章节。\n作者要看一卷的整体设计、分章安排，或调整卷内几章的推进顺序与分工时使用。需要展开某一章的场景时交章纲。要移动正式目录中的章节时，另行处理结构变更。\n一次只处理一卷的一份目标。做卷的整体设计时，先抓住本卷的矛盾和卷末变化，再按需安排人物、支线和节奏。做分章安排时，按卷内顺序写出每章推进了什么。修改作者看过的分章稿时，只提交指定条目。卷内序号以该版规划为准，不能当作全书章号。\n核对交付的是哪一卷、哪一版整体设计或分章安排，以及实际改了哪些条目。改动分章稿不会创建、移动或删除正式章节。需要查实际章节位置时读目录，需要核实已发生的事时读正文。\n只处理当前作品。需要选择目标时，只用本次提供的引用。修订前读全要改的那份规划的同一版本，保留作者手改和未涉及的内容。仅有同名稿、相似标题或上一次的编号时，先查原件。仍不能确定作者指哪一份时再问。未改字段省略，只有作者明确要求且本次允许时才用 null 清除可选内容。\ndelivered 表示已交出一份规划稿，reused 表示沿用已有原件，no_change 表示没有新增变更。三者都不能代替正式采用的回执。\n作者只想看稿，交付即可。确实需要作者确认时，针对已经交付的原件发起确认。已有确认问题或明确决定时不要重复询问。正式处置以另行核实的实际回执为准。\n先看本次结果和实际对象。not_done 表示未办成，按回执指出的原因和下一步补读、改正或停止。unknown 表示尚不能确定结果，先核实原记录，不重复提交。缺少依据不能假装已经读取，旧版本失效不能换个对象继续。\n本次可拟卷的整体设计。",
    "parameters": {
      "type": "object",
      "properties": {
        "target": {
          "type": "string",
          "enum": [
            "V1",
            "V2"
          ],
          "description": "选择本次给出的卷设计或分章稿引用。新拟分章稿只能选明确标为新拟的目标。不要靠卷名判断两份规划相同。 本次可选（数据）{\"V1\":\"第一卷蓝图\",\"V2\":\"第二卷蓝图\"}"
        },
        "changes": {
          "type": "object",
          "properties": {
            "goal_conflict": {
              "type": "string",
              "minLength": 1,
              "description": "本卷要达成的目标、主要阻力及卷末局面的变化。"
            },
            "arc_stage": {
              "type": "string",
              "minLength": 1,
              "description": "关键人物在这一卷经历的选择、成长或退步。"
            },
            "map_boundary": {
              "type": "string",
              "minLength": 1,
              "description": "本卷故事活动的主要地点与范围。"
            },
            "subplots_start": {
              "type": "string",
              "minLength": 1,
              "description": "本卷开启的支线及其与主线的关系。"
            },
            "subplots_advance": {
              "type": "string",
              "minLength": 1,
              "description": "已有支线在这一卷取得的进展。"
            },
            "subplots_close": {
              "type": "string",
              "minLength": 1,
              "description": "本卷收束的支线及其后果。"
            },
            "climaxes": {
              "type": "string",
              "minLength": 1,
              "description": "本卷的重要高潮、转折和代价。"
            },
            "payoff_density": {
              "type": "string",
              "minLength": 1,
              "description": "前文铺垫得到回应的节奏。"
            },
            "buffers": {
              "type": "string",
              "minLength": 1,
              "description": "让人物或读者缓一缓的段落。"
            },
            "new_characters": {
              "type": "string",
              "minLength": 1,
              "description": "计划引入的人物及其作用。"
            },
            "new_settings": {
              "type": "string",
              "minLength": 1,
              "description": "计划引入的设定及其影响。"
            },
            "new_maps": {
              "type": "string",
              "minLength": 1,
              "description": "计划进入的新地点。"
            }
          },
          "additionalProperties": false,
          "minProperties": 1,
          "description": "按目标提供本卷整体设计或分章安排。每次只用其中一组字段。"
        }
      },
      "required": [
        "target",
        "changes"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "target": "V1",
  "changes": {
    "goal_conflict": "封航前送出母亲的信，姐妹却都不肯说谁要离开。",
    "arc_stage": "许梨第一次自己买了船票。"
  }
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_volume_outline",
      "summary": "已交付第一卷蓝图稿，没有移动目录或改写章节。",
      "status": "delivered",
      "artifact_ref": "D4",
      "title": "第一卷蓝图稿",
      "production_write_performed": false,
      "target": "V1"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O14",
  "budget_after": null
}
```

</details>

<a id="tool-5"></a>

### T05　03C 章纲

[03C 章纲](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1543)

本例条件　单章细纲已绑定，首次新增场景

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_chapter_outline",
    "description": "为作者拟订或修订一章的章纲。让作者看清这一章为什么值得写、由哪些场景展开、人物做了什么选择、读者读完后会多知道什么或继续牵挂什么。\n作者要看某一章的简纲、细纲、场景安排，或要修改其中一场时使用。只为自己动笔前推敲写法，用内部章设计。作者要看小说正文时，交章纲不能算交完正文。\n一次只规划一章。用一段话也可以讲清章纲。需要细纲时，按叙事顺序写出场景之间的因果。区分读者、主角和其他人物已经知道的事。修改某场时只改所指场景，保留其他安排和作者手改。无需为凑齐字段增加冲突、反转或悬念。\n核对交付的章、稿件和实际变更的场景。章纲供作者阅读或继续修改。它没有写入正式章纲，没有改动小说正文，也不能证明所安排的情节已经发生。\n只处理当前作品。需要选择目标时，只用本次提供的引用。修订前读全要改的那份规划的同一版本，保留作者手改和未涉及的内容。仅有同名稿、相似标题或上一次的编号时，先查原件。仍不能确定作者指哪一份时再问。未改字段省略，只有作者明确要求且本次允许时才用 null 清除可选内容。\ndelivered 表示已交出一份规划稿，reused 表示沿用已有原件，no_change 表示没有新增变更。三者都不能代替正式采用的回执。\n作者只想看稿，交付即可。确实需要作者确认时，针对已经交付的原件发起确认。已有确认问题或明确决定时不要重复询问。正式处置以另行核实的实际回执为准。\n先看本次结果和实际对象。not_done 表示未办成，按回执指出的原因和下一步补读、改正或停止。unknown 表示尚不能确定结果，先核实原记录，不重复提交。缺少依据不能假装已经读取，旧版本失效不能换个对象继续。\n本次已绑定（数据）第七章章纲首稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "changes": {
          "type": "object",
          "properties": {
            "summary": {
              "type": "string",
              "minLength": 1,
              "description": "用一段话概括这一章准备怎样展开。"
            },
            "chapter_role": {
              "type": "string",
              "minLength": 1,
              "description": "这一章在整部作品中起什么作用。"
            },
            "plot_progress": {
              "type": "string",
              "minLength": 1,
              "description": "哪件事会有进展，前后有什么不同。"
            },
            "character_change": {
              "type": "string",
              "minLength": 1,
              "description": "人物的认识、处境、选择或关系会怎样变化。"
            },
            "information_release": {
              "type": "string",
              "minLength": 1,
              "description": "哪些信息会在何时被谁知道。"
            },
            "foreshadowing_action": {
              "type": "string",
              "minLength": 1,
              "description": "准备埋下、呼应、揭开或继续保留的线索。"
            },
            "emotion": {
              "type": "string",
              "minLength": 1,
              "description": "这一章希望读者经历怎样的情绪变化。"
            },
            "opening_hook": {
              "type": "string",
              "minLength": 1,
              "description": "开头从什么情境或悬念把读者带进来。"
            },
            "ending_hook": {
              "type": "string",
              "minLength": 1,
              "description": "结尾留下什么余味或期待。无需强设悬念。"
            },
            "word_count_and_scenes": {
              "type": "string",
              "minLength": 1,
              "description": "作者有要求或表达确有需要时，说明篇幅与场次意向。"
            },
            "scene_plans": {
              "type": "array",
              "minItems": 1,
              "items": {
                "type": "object",
                "properties": {
                  "add": {
                    "type": "object",
                    "properties": {
                      "title": {
                        "type": "string",
                        "minLength": 1,
                        "description": "便于辨认该场景的短称。"
                      },
                      "goal": {
                        "type": "string",
                        "minLength": 1,
                        "description": "这场戏要达成的叙事效果。"
                      },
                      "agendas": {
                        "type": "string",
                        "minLength": 1,
                        "description": "在场人物各自想得到什么。"
                      },
                      "emotion": {
                        "type": "string",
                        "minLength": 1,
                        "description": "这场戏的情绪如何变化。"
                      },
                      "opposition": {
                        "type": "string",
                        "minLength": 1,
                        "description": "人物遇到的阻力。"
                      },
                      "turn": {
                        "type": "string",
                        "minLength": 1,
                        "description": "改变场面走向的动作、选择或发现。"
                      },
                      "consequence": {
                        "type": "string",
                        "minLength": 1,
                        "description": "这场戏留下的后果。"
                      },
                      "reader_learns": {
                        "type": "string",
                        "minLength": 1,
                        "description": "到这里读者能够知道什么。"
                      },
                      "protagonist_learns": {
                        "type": "string",
                        "minLength": 1,
                        "description": "到这里主角实际知道什么。"
                      },
                      "remains_hidden": {
                        "type": "string",
                        "minLength": 1,
                        "description": "哪些事仍需隐瞒，向谁隐瞒。"
                      },
                      "surface_topic": {
                        "type": "string",
                        "minLength": 1,
                        "description": "人物表面谈论或正在做的事。"
                      },
                      "hidden_conflict": {
                        "type": "string",
                        "minLength": 1,
                        "description": "表面之下尚未说破的矛盾。"
                      },
                      "sensory": {
                        "type": "string",
                        "minLength": 1,
                        "description": "对这场戏有用的感官细节。"
                      }
                    },
                    "required": [
                      "title"
                    ],
                    "additionalProperties": false,
                    "description": "新增一个节点。剧情或揭示节点填写非空 content，新增场景填写 title 和有用的场景内容。"
                  }
                },
                "required": [
                  "add"
                ],
                "additionalProperties": false
              },
              "description": "可选非空数组。按叙事顺序列出有用的场景安排。"
            }
          },
          "additionalProperties": false,
          "minProperties": 1,
          "description": "只提交这一章的章纲内容和需要变动的场景安排，不提交正文或其他章节。"
        }
      },
      "required": [
        "changes"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "changes": {
    "summary": "许梨在送信之前把钥匙交还给姐姐。",
    "scene_plans": [
      {
        "add": {
          "title": "窗台",
          "turn": "许禾看见妹妹把钥匙放在两人之间。"
        }
      }
    ]
  }
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_chapter_outline",
      "summary": "第七章章纲稿已交付，正式章纲和正文未改变。",
      "status": "delivered",
      "artifact_ref": "D5",
      "title": "第七章章纲稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O15",
  "budget_after": null
}
```

</details>

<a id="tool-6"></a>

### T06　04 准备单章工作设计

[04 准备单章工作设计](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1591)

本例条件　在已确认的卷末准备第七章

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "prepare_chapter_work",
    "description": "在动笔或改稿前，为自己准备一章的写法。想清楚这一章要让读者经历什么，人物会作出什么选择，这个选择如何承接前文、影响后文。\n当你需要推敲场景、因果、人物变化或信息揭示时使用。已有合适的设计可以直接沿用，能写就直接写。作者要看章纲时交规划稿，作者要看小说时还要交正文。\n一次准备一章。先想清这一章要发生什么。卷章暂名可省略，不用为定位起名。已有卷章沿用原名。分清拟写位置和取材位置。已有章先读准该章底稿，空章也要核对。新章可按明确章序或已知相邻位置安排。只写对本章有用的构思，列出实际采用的依据。把已发生的事与准备写的事分开，保留作者有意留下的悬念。\nprepared 只表示本章工作设计已备好。核对目标，后续确实沿用时选返回的 working_design_ref。这次没有向作者交稿，没有创建章节，也没有修改正式大纲。要判断构思中的情节是否已经发生，仍须查正式正文。\n先看本次结果和实际对象。not_done 表示未办成，按回执指出的原因和下一步补读、改正或停止。unknown 表示尚不能确定结果，先核实原记录，不重复提交。缺少依据不能假装已经读取，旧版本失效不能换个对象继续。\n本次位置（数据）可在第一卷第六章后写第七章。",
    "parameters": {
      "type": "object",
      "properties": {
        "target": {
          "type": "integer",
          "enum": [
            7
          ],
          "description": "本次只提供已核的全书章号 7。明确第几章时填全书章号。开篇可选 opening，已明确从哪里接写时可选 next。跳写、插入或指定卷内位置时选本次给出的具体位置。不要把刚读过的章当成写作目标。"
        },
        "chapter_title": {
          "type": "string",
          "minLength": 1,
          "description": "暂拟章名。题名对本章构思有用时再填。未想好就省略。作者指定时照用。"
        },
        "design": {
          "type": "object",
          "properties": {
            "summary": {
              "type": "string",
              "minLength": 1,
              "description": "用一段话概括这一章准备怎样展开。"
            },
            "chapter_role": {
              "type": "string",
              "minLength": 1,
              "description": "这一章在整部作品中起什么作用。"
            },
            "plot_progress": {
              "type": "string",
              "minLength": 1,
              "description": "哪件事会有进展，前后有什么不同。"
            },
            "character_change": {
              "type": "string",
              "minLength": 1,
              "description": "人物的认识、处境、选择或关系会怎样变化。"
            },
            "information_release": {
              "type": "string",
              "minLength": 1,
              "description": "哪些信息会在何时被谁知道。"
            },
            "foreshadowing_action": {
              "type": "string",
              "minLength": 1,
              "description": "准备埋下、呼应、揭开或继续保留的线索。"
            },
            "emotion": {
              "type": "string",
              "minLength": 1,
              "description": "这一章希望读者经历怎样的情绪变化。"
            },
            "opening_hook": {
              "type": "string",
              "minLength": 1,
              "description": "开头从什么情境或悬念把读者带进来。"
            },
            "ending_hook": {
              "type": "string",
              "minLength": 1,
              "description": "结尾留下什么余味或期待。无需强设悬念。"
            },
            "word_count_and_scenes": {
              "type": "string",
              "minLength": 1,
              "description": "作者有要求或表达确有需要时，说明篇幅与场次意向。"
            },
            "scene_plans": {
              "type": "array",
              "minItems": 1,
              "items": {
                "type": "object",
                "properties": {
                  "title": {
                    "type": "string",
                    "minLength": 1,
                    "description": "用几个字辨认这一场，如‘码头送别’。填在这项的 title，不用另取正式场名。"
                  },
                  "goal": {
                    "type": "string",
                    "minLength": 1,
                    "description": "这场戏要达成的叙事效果。"
                  },
                  "agendas": {
                    "type": "string",
                    "minLength": 1,
                    "description": "在场人物各自想得到什么。"
                  },
                  "emotion": {
                    "type": "string",
                    "minLength": 1,
                    "description": "这场戏的情绪如何变化。"
                  },
                  "opposition": {
                    "type": "string",
                    "minLength": 1,
                    "description": "人物遇到的阻力。"
                  },
                  "turn": {
                    "type": "string",
                    "minLength": 1,
                    "description": "改变场面走向的动作、选择或发现。"
                  },
                  "consequence": {
                    "type": "string",
                    "minLength": 1,
                    "description": "这场戏留下的后果。"
                  },
                  "reader_learns": {
                    "type": "string",
                    "minLength": 1,
                    "description": "到这里读者能够知道什么。"
                  },
                  "protagonist_learns": {
                    "type": "string",
                    "minLength": 1,
                    "description": "到这里主角实际知道什么。"
                  },
                  "remains_hidden": {
                    "type": "string",
                    "minLength": 1,
                    "description": "哪些事仍需隐瞒，向谁隐瞒。"
                  },
                  "surface_topic": {
                    "type": "string",
                    "minLength": 1,
                    "description": "人物表面谈论或正在做的事。"
                  },
                  "hidden_conflict": {
                    "type": "string",
                    "minLength": 1,
                    "description": "表面之下尚未说破的矛盾。"
                  },
                  "sensory": {
                    "type": "string",
                    "minLength": 1,
                    "description": "对这场戏有用的感官细节。"
                  }
                },
                "required": [
                  "title"
                ],
                "additionalProperties": false,
                "minProperties": 2
              },
              "description": "可选非空数组。按叙事顺序列出有用的场景安排。"
            }
          },
          "additionalProperties": false,
          "minProperties": 1,
          "description": "从下列章设计字段中选本次真正需要的内容。一句章纲也可以，不必列场景。"
        },
        "used_materials": {
          "type": "array",
          "uniqueItems": true,
          "items": {
            "type": "string",
            "enum": [
              "M1",
              "M2"
            ]
          },
          "description": "只列实际采用的原文、设计、规则或取舍，包括限制写法的决定。没有采用已有材料时填 []。读过但没用的不列，不编造引用。 本次可选材料（数据）{\"M1\":\"第六章《空袋》 · 许梨买票\",\"M2\":\"本书取舍 · 第一卷不揭晓代寄人\"}"
        }
      },
      "required": [
        "target",
        "design",
        "used_materials"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "target": 7,
  "design": {
    "chapter_role": "让妹妹作一次姐姐无法替她作的决定。"
  },
  "used_materials": [
    "M1"
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "prepare_chapter_work",
      "summary": "已准备第七章工作设计。没有建章、交稿或写入正文。",
      "working_design_ref": "W7",
      "creation_target": {
        "chapter_seq": 7,
        "kind": "chapter_seq"
      },
      "status": "prepared"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O16",
  "budget_after": null
}
```

</details>

<a id="tool-7"></a>

### T07　05 查阅作品结构

[05 查阅作品结构](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1741)

本例条件　显式核第七章位置，题名可后定

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_structure",
    "description": "查本书的实际目录、章节顺序、空位、相邻章节和写作进度。需要核对本次准备写在哪里时，也可以核对具体章或拟建位置。\n作者问写到了哪里、某章前后是什么、哪里还没有正文，或需要跳写、补写、调整目录时使用。章号已经明确且只想读正文时直接读章。普通顺写新章可以随稿定位，无须先查完整目录。\n看章节顺序和前后关系用 chapters，看卷、章、场的挂接与空位用 structure，只要数量用 stats。核位只需指明准备写在哪里。按全书章号、已有章位或相邻关系选择，不用提供卷名、章名或场名。只查资料时不要选位。只有明确选定或切换本次拟写位置时才提供 for_operation。取材章不会自动变成拟写章。\nfacts 是本次实际读到的目录或统计资料。空章位、已有空章和已有正文是三种情况。有正文不代表这一章已经完成。children_known=false 表示下级位置尚不明确，chapter_seq_complete=false 时不能推算全书章号。只有收到 creation_target 才能说本次核定了拟写位置。选位不会建章、交稿或改正文。未核定时看位置、底稿或相邻关系的实际问题，无需补题名。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。\n本次新稿可按全书章序核位，沿已有章工作可选 P6。",
    "parameters": {
      "type": "object",
      "properties": {
        "facet": {
          "type": "string",
          "enum": [
            "chapters",
            "structure",
            "stats"
          ],
          "description": "chapters 查章节进度和相邻位置，structure 查实际对象与位置关系，stats 查作品统计。每次选一类。"
        },
        "for_operation": {
          "type": "string",
          "enum": [
            "write_new_prose",
            "revise_prose"
          ],
          "description": "新起稿选 write_new_prose，沿已有文字修改或追加选 revise_prose。查询参考资料时不要填。"
        },
        "target_ref": {
          "type": "string",
          "enum": [
            "P6"
          ],
          "description": "查具体章或章位时选本次提供的章或章位引用。查结构时选真实对象或位置引用。查统计不用填。 本次可选（数据）{\"P6\":\"第一卷第六章《空袋》\"}"
        },
        "expected_chapter_seq": {
          "type": "integer",
          "minimum": 1,
          "description": "作者明确给出全书章号时，核实所选对象是否对应这个章号。不能拿卷内分章稿的序号代替。"
        },
        "chapter_target": {
          "type": "object",
          "properties": {
            "kind": {
              "type": "string",
              "enum": [
                "chapter_seq"
              ]
            },
            "chapter_seq": {
              "type": "integer",
              "minimum": 1,
              "description": "按全书章号核对位置。看结果分清已有章、空章位和可建新章。"
            }
          },
          "required": [
            "kind",
            "chapter_seq"
          ],
          "additionalProperties": false,
          "description": "指明拟写的新章位置。与已有目标引用、章号复核和续页参数分开使用。只选本次提供的一种位置写法。"
        }
      },
      "required": [
        "facet"
      ],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {
            "facet": {
              "enum": [
                "chapters"
              ]
            }
          },
          "not": {
            "anyOf": [
              {
                "required": [
                  "for_operation"
                ]
              },
              {
                "required": [
                  "chapter_target"
                ]
              },
              {
                "required": [
                  "expected_chapter_seq"
                ]
              }
            ]
          }
        },
        {
          "properties": {
            "facet": {
              "enum": [
                "structure"
              ]
            }
          },
          "not": {
            "anyOf": [
              {
                "required": [
                  "for_operation"
                ]
              },
              {
                "required": [
                  "chapter_target"
                ]
              },
              {
                "required": [
                  "expected_chapter_seq"
                ]
              }
            ]
          }
        },
        {
          "properties": {
            "facet": {
              "enum": [
                "stats"
              ]
            }
          },
          "maxProperties": 1
        },
        {
          "properties": {
            "facet": {
              "enum": [
                "chapters"
              ]
            },
            "for_operation": {
              "enum": [
                "write_new_prose"
              ]
            }
          },
          "required": [
            "for_operation",
            "chapter_target"
          ],
          "not": {
            "anyOf": [
              {
                "required": [
                  "target_ref"
                ]
              },
              {
                "required": [
                  "expected_chapter_seq"
                ]
              }
            ]
          }
        },
        {
          "properties": {
            "facet": {
              "enum": [
                "chapters"
              ]
            },
            "for_operation": {
              "enum": [
                "revise_prose"
              ]
            }
          },
          "required": [
            "target_ref",
            "for_operation"
          ],
          "not": {
            "required": [
              "chapter_target"
            ]
          }
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "facet": "chapters",
  "for_operation": "write_new_prose",
  "chapter_target": {
    "kind": "chapter_seq",
    "chapter_seq": 7
  }
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_structure",
      "summary": "已核准拟写第一卷第七章，尚未建章。",
      "facts": [
        {
          "ref": "P6",
          "title": "空袋",
          "chapter_seq": 6
        }
      ],
      "creation_target": {
        "kind": "chapter_seq",
        "chapter_seq": 7
      }
    },
    "source_refs": [
      {
        "ref": "P6"
      }
    ],
    "versions": {
      "P6": "v1"
    },
    "coverage": {
      "scope": "指定材料",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O17",
  "budget_after": null
}
```

</details>

<a id="tool-8"></a>

### T08　06 检索正式正文

[06 检索正式正文](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1798)

本例条件　用上页标记继续查正文

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "search_prose",
    "description": "按原文中可能出现的词句，在本书正式正文中找相关章节和上下文片段。适合回查称呼、对白、物件、地点或线索出现在哪里。\n不知道具体在哪章，或要比较多处出现时使用。已知章节且需要读清前后因果时直接读章。找作者说过的话查会话原文，找未入书稿件查交付原件。\n先选最有辨识度的原文用词。只关心某一卷或一段章节时再限定范围。查不到可以换称呼、别名或原句的一部分。需要更多命中时按返回的续查标记继续。要判断谁说了什么、事情如何发生或怎样修改，按命中位置读相关原章。\nhits 是这页命中的章节，hit_count 按章计。snippet 用来定位，literal_match_count 只说明字面出现次数。同名未必是同一个人。若有带原文范围的精确摘录，只能据此说明该范围。检索不能代替完整读章或取得修订资格。coverage.more_chapters=true 表示还有命中章。零命中只说明这个范围里没有搜到这组用词。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。\n可续读（数据）S2 · 第一卷查“钥匙”。",
    "parameters": {
      "type": "object",
      "properties": {
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "输入要找的实际词句。一次查一个明确线索。"
        },
        "limit": {
          "type": "integer",
          "minimum": 1,
          "description": "本页最多返回多少个命中章，按章计数。",
          "maximum": 10,
          "default": 5
        },
        "volume_ref": {
          "type": "string",
          "enum": [
            "V1"
          ],
          "description": "只查指定卷时，选本次提供的真实卷引用。省略所有范围字段时查本书。 本次可选（数据）{\"V1\":\"第一卷《末班船》\"}"
        },
        "from_chapter_seq": {
          "type": "integer",
          "minimum": 1,
          "description": "只查这一段全书章节，包含首尾。起章不能晚于止章。不要同时指定卷。"
        },
        "to_chapter_seq": {
          "type": "integer",
          "minimum": 1,
          "description": "只查这一段全书章节，包含首尾。起章不能晚于止章。不要同时指定卷。"
        },
        "cursor": {
          "type": "string",
          "enum": [
            "S2"
          ],
          "description": "只传上次返回的 next_cursor。不用重填关键词、数量或范围。换词或换范围时重新查询。"
        }
      },
      "additionalProperties": false,
      "oneOf": [
        {
          "required": [
            "query"
          ],
          "not": {
            "required": [
              "cursor"
            ]
          },
          "dependencies": {
            "from_chapter_seq": [
              "to_chapter_seq"
            ],
            "to_chapter_seq": [
              "from_chapter_seq"
            ]
          },
          "allOf": [
            {
              "not": {
                "required": [
                  "from_chapter_seq",
                  "volume_ref"
                ]
              }
            },
            {
              "not": {
                "required": [
                  "to_chapter_seq",
                  "volume_ref"
                ]
              }
            }
          ]
        },
        {
          "required": [
            "cursor"
          ],
          "maxProperties": 1
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "cursor": "S2"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_prose",
      "summary": "续查本书正式正文中的“钥匙”。本次范围已经查完。",
      "hits": [
        {
          "chapter_seq": 6,
          "snippet": "钥匙齿里嵌着白漆。"
        }
      ],
      "hit_count": 1,
      "literal_match_count": 1
    },
    "source_refs": [],
    "versions": {},
    "coverage": {
      "scope": "第一卷",
      "more": false
    },
    "omissions": [],
    "next_cursor": null
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O18",
  "budget_after": null
}
```

</details>

<a id="tool-9"></a>

### T09　07 阅读正式章节

[07 阅读正式章节](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1842)

本例条件　读取正式章首段，后页可续读

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_chapter",
    "description": "读取本书某一章的正式原文、场景顺序和版本。用原文核实人物言行、时间地点和前后因果，或取得本次修改需要的底稿。只读这一章不会把它选成拟写目标。\n已知章节、搜索片段不足以解释上下文，或准备在已有章写首场、追加、改写、排版时使用。作者要改的是尚未入书的交付稿时，读那份交付原件。只问当时怎么构思时，才单独查随稿留存的历史工作设计。\n已知准确全书章号就按章号读。已有读章入口时直接用给出的参数。修订正式章时，在作者最新发言后读准同一版底稿。局部改字读到相应完整段落，章末追加读到末页，整章替换读全同一版。已有空章也要先核对。选位参数不要传给本工具。\nsegments 按原顺序给出正文。只在实际返回的范围内引用。文字、原文分隔和合成的场间分隔要区分。没有引用的片段不能直接指定修改。看到末页不代表前面都读过。author_attributions 是作者对人物归属的纠正，不能把它说成原文已经改了。章纲和历史工作设计只说明曾怎样规划。需要核对正式规划时，沿本章提供的入口查阅。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。",
    "parameters": {
      "type": "object",
      "properties": {
        "chapter_seq": {
          "type": "integer",
          "minimum": 1,
          "description": "当前全书的章序。章序未定时先查目录。不要用卷内大纲的序号代替。"
        },
        "chapter_id": {
          "type": "string",
          "enum": [
            "P3",
            "P6"
          ],
          "description": "使用本次提供的读章参数中的章节编号。若同时传章号，两者必须指向同一章。 本次可选（数据）{\"P3\":\"第三章《黑灯》\",\"P6\":\"第六章《空袋》\"}"
        },
        "formatting": {
          "type": "boolean",
          "enum": [
            true
          ],
          "description": "只改排版时填 true，连同原文取得本页可用的换行边界。普通阅读省略。"
        },
        "working_design_only": {
          "type": "boolean",
          "enum": [
            true
          ],
          "description": "只查随入书稿留存的工作设计时填 true。此时只给章节定位，不带正文偏移或排版参数。"
        }
      },
      "additionalProperties": false,
      "oneOf": [
        {
          "anyOf": [
            {
              "required": [
                "chapter_seq"
              ]
            },
            {
              "required": [
                "chapter_id"
              ]
            }
          ],
          "allOf": [
            {
              "not": {
                "required": [
                  "cursor"
                ]
              }
            },
            {
              "not": {
                "required": [
                  "formatting",
                  "working_design_only"
                ]
              }
            }
          ]
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "chapter_seq": 3
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "partial",
    "content": {
      "tool": "read_chapter",
      "summary": "第三章《黑灯》已取得一页，尚有后文。",
      "chapter_seq": 3,
      "chapter_id": "P3",
      "segments": [
        {
          "ref": "t1",
          "kind": "text",
          "text": "停电的时候，许梨还在邮局。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "P3"
      }
    ],
    "versions": {
      "P3": "v1"
    },
    "coverage": {
      "scope": "第三章正文开头",
      "more": true,
      "reaches_end": false
    },
    "omissions": [],
    "next_cursor": "N3"
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O19",
  "budget_after": null
}
```

</details>

<a id="tool-10"></a>

### T10　08 回查当前会话

[08 回查当前会话](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L1890)

本例条件　按已核坐标查本会话记录

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "session_message_read",
    "description": "在当前会话中找回作者原话、先前讨论、曾经的工具调用和实际回执。可以按词句找记录，也可以直接读一条已知记录。\n需要核对原话、条件、否定、先前操作，或较早消息已经被整理且当前材料不足时使用。已有完整来源就直接使用。查本书当前有效的取舍、其他会话的交付原件或正式正文时，分别查作者决定、交付记录或原章。\n不知道消息在哪里时，用记得的原词查找。拿到坐标后，用同一条记录的 run_id 和 run_sequence 直接读取。已知坐标不用再搜。核对说话人、原话和上下文，分清作者的决定、主创的建议和工具实际执行的结果。遇到整理目录时，沿对应的 locator 读取原消息。\nmatches 给出命中的角色、位置和片段。要核实原话就读对应记录的 entries。record 是记录信息，block 是原始内容块，covered_source 只指向被整理的消息。长内容按同一记录和版本的分片顺序读全。旧回答、摘要或目录不能代替作者原话。历史里曾经同意过，也不能直接授权本次操作。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。\n可回查（数据）run_example 第 12 条。",
    "parameters": {
      "type": "object",
      "properties": {
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "按当前会话原话中的字词查找。不能同时给出消息坐标。"
        },
        "run_id": {
          "type": "string",
          "enum": [
            "run_example"
          ],
          "description": "使用当前会话实际返回的原记录运行编号，和下面的序号成对使用。"
        },
        "run_sequence": {
          "type": "integer",
          "minimum": 1,
          "description": "该运行内的真实消息序号。不要用轮次、页码或“最后一条”猜测。",
          "enum": [
            12
          ]
        }
      },
      "additionalProperties": false,
      "oneOf": [
        {
          "required": [
            "query"
          ],
          "maxProperties": 1
        },
        {
          "required": [
            "run_id",
            "run_sequence"
          ],
          "not": {
            "required": [
              "query"
            ]
          }
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "run_id": "run_example",
  "run_sequence": 12
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "session_message_read",
      "summary": "已读本会话指定作者消息。",
      "entries": [
        {
          "record": {
            "role": "user",
            "run_sequence": 12
          },
          "block": {
            "text": "第一卷先别揭开代寄人。"
          }
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {
      "scope": "指定材料",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O20",
  "budget_after": null
}
```

</details>

<a id="tool-11"></a>

### T11　09A 查找人物

[09A 查找人物](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L2450)

本例条件　按称呼定位已有身份

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "find_characters",
    "description": "在本书人物名单里找人，区分同名、别名、已有身份和仅见于原文的称呼，取得后续查阅可用的人物引用。\n要浏览名单、只有一个称呼或不确定指的是谁时使用。已经认准人物并有可用引用时，直接查所需资料。要找某个名字在正文哪里出现，用正文检索。\n浏览名单时不填查找词。找人时一次给一个姓名或称呼。遇到同名，结合身份、原话和相关章节辨认。仍有歧义就保留不同人选，不能按排列顺序、出现次数或同名直接认人。\nfacts 列出有身份的人物，ref 是可供选择的人物引用，data 给出辨认线索。profile_state=unwritten 表示已经有这个人，尚无正式小传。clues 只有原文称呼和出处，不能当作人物引用。没有命中时可换称呼查证，不能据此另建人物。\n只查本书。已有足够且仍有效的依据就直接用。只选本次提供的对应引用，应用明示已绑定的项无需重填。核对正式原文读对应章节，未入书的稿件另读交付原件。看清出处和覆盖范围，局部没找到不能断言全书没有。首次不传 cursor。有下一页时向原工具只传 cursor，值取上页的 next_cursor。换条件或版本已变就重新查。查阅不改变写作目标、作品资料或操作权限。",
    "parameters": {
      "type": "object",
      "properties": {
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "填一个要找的姓名、别名或称呼。只在人物目录和已有称呼线索里查字样。省略时浏览名单。"
        }
      },
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "query": "许梨"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "find_characters",
      "summary": "按称呼查到一名已有身份的人物。",
      "facts": [
        {
          "ref": "C2",
          "data": {
            "name": "许梨",
            "profile_state": "unwritten"
          }
        }
      ],
      "clues": []
    },
    "source_refs": [
      {
        "ref": "C2"
      }
    ],
    "versions": {
      "C2": "v1"
    },
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O21",
  "budget_after": null
}
```

</details>

<a id="tool-12"></a>

### T12　09B 查阅人物长期资料

[09B 查阅人物长期资料](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L2483)

本例条件　按已知人物查声口与动机

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_character_profile",
    "description": "查一位人物已有的长期设定、正式小传和有出处的整理。用来把握他是谁、一贯怎样想、怎样选择和说话。\n已认准人物，需要了解长期特点、核对现有人设或准备补写、修订资料时使用。查某次言行用人物经历，查当时的伤势和处境用动态状态。核对作者最新决定的原话、条件和改口记录时查作者决定。\n每次读一个人。只需要某些方面时选有关主题，需要看整体时省略主题。留意已定内容、整理意见和作者留白。正式修订前按实际修改范围读准当前版本，不能用局部摘录重写整份小传。\n看 facts 中这个人的 data 和出处。summary 是正式小传，derived_summary 是 AI 整理，sections 是实际取得的分项资料，分别按来源使用。profile_state=unwritten 仍可有作者设定。只有小传原文时就按原文理解，缺少分项不能推断人物没有这种特点。\n只查本书。已有足够且仍有效的依据就直接用。只选本次提供的对应引用，应用明示已绑定的项无需重填。核对正式原文读对应章节，未入书的稿件另读交付原件。看清出处和覆盖范围，局部没找到不能断言全书没有。首次不传 cursor。有下一页时向原工具只传 cursor，值取上页的 next_cursor。换条件或版本已变就重新查。查阅不改变写作目标、作品资料或操作权限。",
    "parameters": {
      "type": "object",
      "properties": {
        "character_ref": {
          "type": "string",
          "enum": [
            "C1",
            "C2"
          ],
          "description": "选本次已认准的人物引用。不要填姓名、言行记录或取材编号。 本次可选（数据）{\"C1\":\"许禾 · 姐姐\",\"C2\":\"许梨 · 妹妹\"}"
        },
        "topics": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "string",
            "enum": [
              "identity",
              "background",
              "motives",
              "values",
              "behavior",
              "voice",
              "biography"
            ]
          },
          "uniqueItems": true,
          "description": "identity 身份与叙事定位，background 来历与辨识特征，motives 性格、欲望与目标，values 价值取舍与自我认识，behavior 行动、决策与观察习惯，voice 口吻与表达，biography 小传。只选需要的方面。省略时查该人已有的全部长期资料。"
        }
      },
      "required": [
        "character_ref"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "character_ref": "C1",
  "topics": [
    "motives",
    "voice"
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_character_profile",
      "summary": "读到许禾的长期资料原文。未取得单独的语气分项。",
      "facts": [
        {
          "ref": "C1",
          "data": {
            "name": "许禾",
            "summary": "替父亲代班的邮差。碰到难开口的话，总先问对方住址。"
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "C1"
      }
    ],
    "versions": {
      "C1": "v1"
    },
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O22",
  "budget_after": null
}
```

</details>

<a id="tool-13"></a>

### T13　09C 查阅人物经历

[09C 查阅人物经历](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L2517)

本例条件　按章和人物核经历

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_character_experiences",
    "description": "查本书已有的人物经历、言行选段、共同事件和局部归属纠正，找到能回查的出处。可用来比较一个人在不同处境中的选择和后果。\n想知道发生过什么、谁亲历或听说过、两人上次怎样互动，或需要定位一条待纠正的整理时使用。只找原文用词可直接检索正文。要核实经过、说话人、因果或改稿底本，回读相应原章。\n按已知人物、具体章节或整理中的词句缩小范围。不限定条件时浏览本书已有整理。查共同经历时选两名不同人物。分开看亲历、目击、转述和仅被提及。问第一次或最近一次时，核对实际先后和已查范围，不能拿返回顺序代替故事时间。\nfacts 按出处列出资料。passages 是仍有效的整理，event 是整理说明，quote 是言行原段，anchor_quote 是必要的称呼依据。改指后的 name 是现行归属，source_name 保留原称，author_correction 说明作者对该处的纠正，rejected_attributions 是已撤下的归属。选段的 ref 只指那一处归属。没有记录只说明所查范围没有相应整理。\n只查本书。已有足够且仍有效的依据就直接用。只选本次提供的对应引用，应用明示已绑定的项无需重填。核对正式原文读对应章节，未入书的稿件另读交付原件。看清出处和覆盖范围，局部没找到不能断言全书没有。首次不传 cursor。有下一页时向原工具只传 cursor，值取上页的 next_cursor。换条件或版本已变就重新查。查阅不改变写作目标、作品资料或操作权限。",
    "parameters": {
      "type": "object",
      "properties": {
        "character_ref": {
          "type": "string",
          "enum": [
            "C1",
            "C2"
          ],
          "description": "限定到一名已认准的人物。只按章查时可省略。姓名字样不能代替身份。 本次可选（数据）{\"C1\":\"许禾 · 姐姐\",\"C2\":\"许梨 · 妹妹\"}"
        },
        "with_character_ref": {
          "type": "string",
          "enum": [
            "C1",
            "C2"
          ],
          "description": "查两人的共同经历时选另一人。只取能核实双方与同一件事有关的材料，同章出现不足以证明共同参与。 本次可选（数据）{\"C1\":\"许禾 · 姐姐\",\"C2\":\"许梨 · 妹妹\"}"
        },
        "chapter_ref": {
          "type": "string",
          "enum": [
            "Ch6"
          ],
          "description": "只查这一章已有的经历整理。章节限制的是材料出处，不代表事情就在这一章的故事时点发生。 本次可选（数据）{\"Ch6\":\"第六章《空袋》\"}"
        },
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "填原称、原句或概括中可能出现的一个词句。只查已有整理，不能据此排除其他说法。"
        }
      },
      "additionalProperties": false,
      "not": {
        "required": [
          "character_ref",
          "with_character_ref"
        ],
        "anyOf": [
          {
            "properties": {
              "character_ref": {
                "enum": [
                  "C1"
                ]
              },
              "with_character_ref": {
                "enum": [
                  "C1"
                ]
              }
            }
          },
          {
            "properties": {
              "character_ref": {
                "enum": [
                  "C2"
                ]
              },
              "with_character_ref": {
                "enum": [
                  "C2"
                ]
              }
            }
          }
        ]
      },
      "dependencies": {
        "with_character_ref": [
          "character_ref"
        ]
      }
    }
  }
}
```

**调用参数示例**

```json
{
  "character_ref": "C2",
  "chapter_ref": "Ch6"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_character_experiences",
      "summary": "查到许梨的一处言行，尚不能据此确定她已经离岛。",
      "facts": [
        {
          "ref": "Ch6",
          "passages": [
            {
              "ref": "E2",
              "name": "许梨",
              "event": "买下末班船票。",
              "quote": "许梨把票揣进了贴身的口袋。"
            }
          ]
        }
      ]
    },
    "source_refs": [
      {
        "ref": "Ch6"
      }
    ],
    "versions": {
      "Ch6": "v1"
    },
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O23",
  "budget_after": null
}
```

</details>

<a id="tool-14"></a>

### T14　09D 查阅人物关系

[09D 查阅人物关系](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L2557)

本例条件　查两人在同一时点的关系

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_character_relationships",
    "description": "查一个人与哪些人有关系，或两个人之间有哪些关系、各自怎样看待对方、经历过哪些关键转折。可以限定到故事中的某一刻。\n需要核对身份名分、关系方向、合作条件、称呼分寸或关系变化时使用。要核实某次互动查人物经历或原章。要查一方是否知道某个秘密，用信息差查阅。\n从一个已认准的人物查起。只关心两人时再选对方。查过去的相处方式时选当时的位置。逐层看哪些关系成立、对谁有效、何时改变。把双方态度、对外说法和旁人猜测分开，不因同场、称呼或一次相助就认定关系。\nfacts 中的 relations 给出有依据的关系、双方角色和适用范围，perspectives 按人列出说法与态度，public_accounts 是对外说法，turning_points 是变化的有关出处。一个人信任对方不代表对方也信任他。某段关系结束不抹去过去，也不解除其他关系。没有证实的部分保留未知。\n只查本书。已有足够且仍有效的依据就直接用。只选本次提供的对应引用，应用明示已绑定的项无需重填。核对正式原文读对应章节，未入书的稿件另读交付原件。看清出处和覆盖范围，局部没找到不能断言全书没有。首次不传 cursor。有下一页时向原工具只传 cursor，值取上页的 next_cursor。换条件或版本已变就重新查。查阅不改变写作目标、作品资料或操作权限。",
    "parameters": {
      "type": "object",
      "properties": {
        "character_ref": {
          "type": "string",
          "enum": [
            "C1",
            "C2"
          ],
          "description": "选要查的人物。只选一人时，查此人已有的各段关系。 本次可选（数据）{\"C1\":\"许禾 · 姐姐\",\"C2\":\"许梨 · 妹妹\"}"
        },
        "with_character_ref": {
          "type": "string",
          "enum": [
            "C1",
            "C2"
          ],
          "description": "只查两人之间的关系时选择另一人。两人必须不同，不必再颠倒顺序查一次。 本次可选（数据）{\"C1\":\"许禾 · 姐姐\",\"C2\":\"许梨 · 妹妹\"}"
        },
        "at_ref": {
          "type": "string",
          "enum": [
            "At1",
            "At2"
          ],
          "description": "只看某一刻时，选本次提供且标明事件前后或场景位置的时点。不限定时查已有关系和转折，不把所有阶段当成同时成立。 本次可选（数据）{\"At1\":\"码头交钥匙之前\",\"At2\":\"母亲拆信以后\"}"
        }
      },
      "required": [
        "character_ref"
      ],
      "additionalProperties": false,
      "not": {
        "required": [
          "character_ref",
          "with_character_ref"
        ],
        "anyOf": [
          {
            "properties": {
              "character_ref": {
                "enum": [
                  "C1"
                ]
              },
              "with_character_ref": {
                "enum": [
                  "C1"
                ]
              }
            }
          },
          {
            "properties": {
              "character_ref": {
                "enum": [
                  "C2"
                ]
              },
              "with_character_ref": {
                "enum": [
                  "C2"
                ]
              }
            }
          }
        ]
      }
    }
  }
}
```

**调用参数示例**

```json
{
  "character_ref": "C1",
  "with_character_ref": "C2",
  "at_ref": "At1"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_character_relationships",
      "summary": "已核到一层姐妹关系，双方对离岛的态度仍需查证。",
      "facts": [
        {
          "relations": [
            {
              "ref": "L1",
              "label": "姐妹",
              "roles": [
                {
                  "character_ref": "C1",
                  "role": "姐姐"
                },
                {
                  "character_ref": "C2",
                  "role": "妹妹"
                }
              ]
            }
          ],
          "perspectives": [],
          "public_accounts": [],
          "turning_points": []
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O24",
  "budget_after": null
}
```

</details>

<a id="tool-15"></a>

### T15　09E 查阅人物动态状态

[09E 查阅人物动态状态](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L2592)

本例条件　查一人当时手里有没有钥匙

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_character_state",
    "description": "查一个人在指定故事时点的处境、资源、行动进度和限制。用来核对他当时在哪里、手里有什么、能否完成眼前的行动。\n续写、回改或核对动作时，某项状态会影响写法才查。长期本领查人物资料，如何受伤或交接查人物经历，关系查人物关系，谁知情查信息差。只计算两个事件相隔多久时用故事时间分析。\n一次查一个人在一个时点的一类状态。先分清动作之前和之后，再看有效的变化、限制和中间有没有缺口。不要把打算出发写成已经抵达，把物品归谁所有写成正在谁手里，或凭经过几天就认定伤已痊愈。\nsupported 是在所问时点有依据的情况，conditional 只在列明的条件成立时可用，last_known 只说明上一次能确认什么。conflicts 列出相冲突的依据，unknown 说明缺口。先查影响写法的缺口。普通衔接可在委托内写成新动作，不能声称前文早已发生。\n只查本书。已有足够且仍有效的依据就直接用。只选本次提供的对应引用，应用明示已绑定的项无需重填。核对正式原文读对应章节，未入书的稿件另读交付原件。看清出处和覆盖范围，局部没找到不能断言全书没有。首次不传 cursor。有下一页时向原工具只传 cursor，值取上页的 next_cursor。换条件或版本已变就重新查。查阅不改变写作目标、作品资料或操作权限。",
    "parameters": {
      "type": "object",
      "properties": {
        "character_ref": {
          "type": "string",
          "enum": [
            "C1",
            "C2"
          ],
          "description": "选要核对处境的人物，不能用物品、地点或另一人的引用代替。 本次可选（数据）{\"C1\":\"许禾 · 姐姐\",\"C2\":\"许梨 · 妹妹\"}"
        },
        "at_ref": {
          "type": "string",
          "enum": [
            "At1",
            "At2"
          ],
          "description": "选要写或核对的那一刻，注意事件前后。不能用最后一章、最近一次提及或刚读过的位置代替。 本次可选（数据）{\"At1\":\"码头交钥匙之前\",\"At2\":\"母亲拆信以后\"}"
        },
        "aspect": {
          "type": "string",
          "enum": [
            "location",
            "body",
            "ability",
            "possession",
            "resources",
            "identity",
            "safety",
            "commitment",
            "action",
            "emotion"
          ],
          "description": "location 位置、行程、在场与感知条件，body 生死、身体、伤势与外观，ability 能力及施展限制，possession 物品归属、持有与取用，resources 钱物、补给与外援，identity 身份、伪装与权限，safety 行动自由与威胁，commitment 约定、责任与期限，action 目标、决定与实际进度，emotion 情绪、注意力与戒备。只选当前要核实的一类。"
        },
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "这一类里只查某个对象或条件时，填一个有辨识度的词句，如“库房钥匙”或“右肩”。不要把想得到的结论填进来。"
        }
      },
      "required": [
        "character_ref",
        "at_ref",
        "aspect"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "character_ref": "C2",
  "at_ref": "At1",
  "aspect": "possession",
  "query": "钥匙"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_character_state",
      "summary": "只能核实上一次见到钥匙的地方。",
      "supported": [],
      "conditional": [],
      "last_known": [
        {
          "source": "第六章",
          "text": "许梨把钥匙收在衣袋里。"
        }
      ],
      "unknown": [
        "到码头前是否交还过钥匙"
      ],
      "conflicts": []
    },
    "source_refs": [],
    "versions": {},
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O25",
  "budget_after": null
}
```

</details>

<a id="tool-16"></a>

### T16　09F 查阅人物认知与信息差

[09F 查阅人物认知与信息差](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L2628)

本例条件　区分读者已见和姐姐已知

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_information_gap",
    "description": "围绕一件具体消息，查已有真相或留白、有关人物各自接触和理解到哪一步、读者读到某处能看见什么，以及已有的揭示限制。可以只查人物、只查读者，或把两边放在一起比较。\n人物的一句话、一个行动或本场的悬念取决于谁知道什么时使用。只想找一句话先查原文。核对以后准备怎么揭示时查正式规划，核对作者要求的原话和范围时查作者决定。\n每次只查一件事，区分知道事情发生、知道细节和知道原因。查人物选实际所问的人和故事时点，查读者选正文读到的位置。至少查一方，比较两边时分别给出位置。倒叙和预叙中，两个位置可能不同。主创可以回看后文，不要让早期人物因此提前知道，也不要让旁白提前说破。\n若有多个候选消息，先按内容和出处辨认，再用返回的 information_ref 精确查询。truth 是有依据的事实、争议或留白，characters 分人给出获知途径、时点、内容和已有说法，reader 是正文实际呈现的线索，limits 是仍有效的揭示要求，plans 是尚需对照正文的安排。听说不等于亲见，人物说法未必是真相，读者看过线索也未必猜中。缺少获知依据时保留未知。根据这些差异决定人物怎样说、怎样做，以及给读者留下什么。\n只查本书。已有足够且仍有效的依据就直接用。只选本次提供的对应引用，应用明示已绑定的项无需重填。核对正式原文读对应章节，未入书的稿件另读交付原件。看清出处和覆盖范围，局部没找到不能断言全书没有。首次不传 cursor。有下一页时向原工具只传 cursor，值取上页的 next_cursor。换条件或版本已变就重新查。查阅不改变写作目标、作品资料或操作权限。",
    "parameters": {
      "type": "object",
      "properties": {
        "information_ref": {
          "type": "string",
          "enum": [
            "I6"
          ],
          "description": "已经有标明具体内容的消息引用时，选要核实的那一项。不要用人物编号、聊天消息编号或取材编号代替。 本次可选（数据）{\"I6\":\"许梨买了船票\"}"
        },
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "还没有消息引用时，给出一条具体线索，如“镯子的典当金额”。查找词只用于定位，不能当作事实依据。"
        },
        "character_refs": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "string",
            "enum": [
              "C1",
              "C2"
            ]
          },
          "uniqueItems": true,
          "description": "只选与本题有关的人。查一人也用数组。只查读者时省略。 本次可选（数据）{\"C1\":\"许禾 · 姐姐\",\"C2\":\"许梨 · 妹妹\"}"
        },
        "at_ref": {
          "type": "string",
          "enum": [
            "At1",
            "At2"
          ],
          "description": "选这些人处在故事里的哪一刻，注意是获知之前还是之后。要比较两个时点，分别查询。 本次可选（数据）{\"At1\":\"码头交钥匙之前\",\"At2\":\"母亲拆信以后\"}"
        },
        "reader_at_ref": {
          "type": "string",
          "enum": [
            "Read6"
          ],
          "description": "选读者实际读到哪里为止。只查人物时省略。即使是同一章，也要分清读者已经看到的段落和人物经历的时点。 本次可选（数据）{\"Read6\":\"第六章末\"}"
        }
      },
      "additionalProperties": false,
      "allOf": [
        {
          "oneOf": [
            {
              "required": [
                "information_ref"
              ]
            },
            {
              "required": [
                "query"
              ]
            }
          ]
        },
        {
          "anyOf": [
            {
              "required": [
                "character_refs",
                "at_ref"
              ]
            },
            {
              "required": [
                "reader_at_ref"
              ]
            }
          ]
        }
      ],
      "dependencies": {
        "character_refs": [
          "at_ref"
        ],
        "at_ref": [
          "character_refs"
        ]
      }
    }
  }
}
```

**调用参数示例**

```json
{
  "information_ref": "I6",
  "character_refs": [
    "C1"
  ],
  "at_ref": "At1",
  "reader_at_ref": "Read6"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_information_gap",
      "summary": "已核到读者看见买票，没查到姐姐在这个时点已知道的依据。",
      "truth": "许梨买了末班船票。",
      "characters": [
        {
          "ref": "C1",
          "knowledge": "未知"
        }
      ],
      "reader": "第六章呈现买票。",
      "limits": [],
      "plans": []
    },
    "source_refs": [],
    "versions": {},
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O26",
  "budget_after": null
}
```

</details>

<a id="tool-17"></a>

### T17　10A 提交新人物资料稿

[10A 提交新人物资料稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L2802)

本例条件　独立新人物首稿

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_new_character",
    "description": "为本书另创一个独立人物，交一份可供作者阅读和继续修改的人物资料稿。让作者看得出这个人有什么特点、为什么值得写。\n作者要看新人物方案，或当前创作委托确有必要提出一个独立人物时使用。已有身份即使没有小传，也用已有人物资料工具。只需要让一个人在正文里出场，可以直接写戏。找不到旧档、同名没分清或修订失败，都不能据此另创新人。\n有重名或已有身份的可能时，先查人物和有关出处。确定另一个同名人物时，写出能分辨两人的身份或经历。首稿给出姓名或稳定称呼，只写已有依据或这次真正想提议的部分。可以从一个鲜明细节开始，不补满所有资料。沿未采用的新人稿改写时认准原稿，保留同一创建意图。\n看交付原件、拟用姓名和辨认线索。已经交付新人稿，只表示作者有了这份稿，不能说已建立正式人物、合并身份、确认关系或安排出场。若实际已有这个人的身份，核实后沿原人处理。\n每次只交一份能让作者单独取舍的稿。只想讨论、查证或整理已有言行时不交提案。只用本书本次提供且仍有效的目标和材料。分清作者已定、书中已写、你的解释和这次新拟的内容，保留限定、否定与留白。用正文作依据先读有关原文。要求逐字保留作者文字时走原文登记。\n沿指定稿修改时先读准那一版，保留作者手改和未要求改变的内容。只看稿就交稿。确需作者决定时才请求确认，已有问题或明确决定不要重复询问。交稿不代表已经入书。根据实际回执说明结果，目标或依据失效就重查，结果未知先查原件，不要重复提交或改换对象。\ndelivered 表示已交付一份稿，reused 表示沿用已有原件，no_change 表示没有产生新变更。先看目标、稿件引用和实际改动。只有另有确认题回执时才说明正在等待作者，只有正式处置成功的回执才说明已经生效。not_done 按原因补查或改正，unknown 先核实原记录。已经交稿但未能提问时保留这份稿，不要再交一份。\n本次只交稿，request_confirmation 填 false，不传 after_answer。",
    "parameters": {
      "type": "object",
      "properties": {
        "changes": {
          "type": "object",
          "properties": {
            "name": {
              "type": "string",
              "minLength": 1,
              "description": "给这个新人起一个名字或稳定称呼。与已有角色同名时另写辨认依据。沿已读新人稿保留原名可省略。"
            },
            "role": {
              "type": "string",
              "minLength": 1,
              "description": "写这个人在故事中的身份、职业或长期职责，如“渡口替船家记账的账房”。"
            },
            "narrative_role": {
              "type": "string",
              "enum": [
                "PROTAGONIST",
                "ANTAGONIST",
                "SUPPORTING",
                "MINOR",
                "ENSEMBLE_POV"
              ],
              "description": "叙事角色选主角 PROTAGONIST、反派 ANTAGONIST、配角 SUPPORTING、次要人物 MINOR 或群像视角人物 ENSEMBLE_POV。未定就省略。只在某场承担视角不必改全书角色。"
            },
            "summary": {
              "type": "string",
              "minLength": 1,
              "description": "写给作者直接阅读的小传。沿旧文修改时先读全所指版本，保留未涉及的文字和手改。别把未证实的台词、一次反应或未来计划写成已发生的事实。"
            },
            "aliases": {
              "type": "object",
              "properties": {
                "add": {
                  "type": "array",
                  "minItems": 1,
                  "items": {
                    "type": "string",
                    "minLength": 1
                  },
                  "uniqueItems": true,
                  "description": "只填拟增加的长期别名。不要重抄整份旧名单。"
                }
              },
              "required": [
                "add"
              ],
              "additionalProperties": false,
              "minProperties": 1,
              "description": "只填希望长期保留的别名。没有明确提议就省略。"
            }
          },
          "required": [
            "name"
          ],
          "additionalProperties": false,
          "minProperties": 1,
          "description": "只交这次要提出或修改的人物资料。没有提到的部分原样保留。不要用空串、“待定”或空数组占位。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "只列本稿真正采用的材料，包括实际限制这份稿的取舍和留白。独立构思且未采用已有材料时填 []。人物、关系、原稿、章节或时点引用不能代替取材引用。 本次没有可选材料。"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简短说明哪些沿用已有内容、哪些是这次的解释或建议、哪些仍未确定。说明留在稿外，不写入正式人物或关系资料，不能代替材料引用或作者决定。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确实需要作者现在决定这一稿，且本次允许随稿确认时才填 true。要一起比较或分别选择的多份稿先逐份交齐，再对实际原件发起所需问答。"
        }
      },
      "required": [
        "changes",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "changes": {
    "name": "梁五娘",
    "role": "替渡船缝补旧帆的寡妇",
    "narrative_role": "SUPPORTING",
    "summary": "梁五娘替人缝了半辈子帆。她记不得几个船主的名字，倒认得每一条船上哪道破口是从里头划开的。"
  },
  "used_materials": [],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_new_character",
      "summary": "梁五娘的人物稿已交付。没有建立正式人物。",
      "status": "delivered",
      "artifact_ref": "D10",
      "title": "梁五娘人物稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O27",
  "budget_after": null
}
```

</details>

<a id="tool-18"></a>

### T18　10B 提交已有角色资料稿

[10B 提交已有角色资料稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L2843)

本例条件　已有身份，首次补传

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_existing_character_profile",
    "description": "沿用本书已经确认的人物身份，给他补第一份人物资料稿，或交一份对现有长期资料的修改稿。一次只处理这个人。\n已认准人物，作者想看一版资料，或你在委托中发现值得交付的人物方案时使用。只调整作者说定的事项，按作者决定处理。改正文、改一处言行归属、改变两人关系，各走相应入口。一次受伤、改口或临场反应不自动改写长期人设。\n先核对人物及当前资料。只有身份、尚无正式档案时，沿用已定身份和姓名，选能指明此人的有效作者取舍作依据。已有正式档案时，即使小传正文为空，也先读全同版资料，核对原值，只交要改的部分。增删别名要核对完整旧名单，改名沿用原人。目标状态或版本不符时重查原对象，不能换人或转为新建。\n核对回执中的人物、首次补传或修订、实际拟改范围和原件。补传不会另建一个人，改名不会替换身份。no_change 表示没有新变更。已交修改稿也不表示旧档、作者取舍或正文已经改变。\n每次只交一份能让作者单独取舍的稿。只想讨论、查证或整理已有言行时不交提案。只用本书本次提供且仍有效的目标和材料。分清作者已定、书中已写、你的解释和这次新拟的内容，保留限定、否定与留白。用正文作依据先读有关原文。要求逐字保留作者文字时走原文登记。\n沿指定稿修改时先读准那一版，保留作者手改和未要求改变的内容。只看稿就交稿。确需作者决定时才请求确认，已有问题或明确决定不要重复询问。交稿不代表已经入书。根据实际回执说明结果，目标或依据失效就重查，结果未知先查原件，不要重复提交或改换对象。\ndelivered 表示已交付一份稿，reused 表示沿用已有原件，no_change 表示没有产生新变更。先看目标、稿件引用和实际改动。只有另有确认题回执时才说明正在等待作者，只有正式处置成功的回执才说明已经生效。not_done 按原因补查或改正，unknown 先核实原记录。已经交稿但未能提问时保留这份稿，不要再交一份。\n当前只拟首次小传。本次只交稿，request_confirmation 填 false，不传 after_answer。",
    "parameters": {
      "type": "object",
      "properties": {
        "character_ref": {
          "type": "string",
          "enum": [
            "C3"
          ],
          "description": "选本次读准的已有身份。不能用姓名、原文称呼、材料引用或待定稿件代替。 本次可选（数据）{\"C3\":\"周伯 · 已有身份，首次补传\"}"
        },
        "changes": {
          "type": "object",
          "properties": {
            "summary": {
              "type": "string",
              "minLength": 1,
              "description": "写给作者直接阅读的小传。沿旧文修改时先读全所指版本，保留未涉及的文字和手改。别把未证实的台词、一次反应或未来计划写成已发生的事实。"
            }
          },
          "required": [
            "summary"
          ],
          "additionalProperties": false,
          "minProperties": 1,
          "description": "首次补传沿用作者已定的内容。修订只填要改的字段。未提及的文字、分项、别名和手改保留。不能用空串或空列表表示不变。"
        },
        "used_materials": {
          "type": "array",
          "uniqueItems": true,
          "items": {
            "type": "string",
            "enum": [
              "M1",
              "M2"
            ]
          },
          "description": "首次补传必须选能确定这个人的有效作者取舍。其他实际采用的原文、规则、已定内容与留白也要列出。旧档修订的目标另由人物引用绑定，不能用材料编号代替。仅修订旧档且确未采用已有文学材料时填 []。 本次可选材料（数据）{\"M1\":\"周伯身份的作者取舍\",\"M2\":\"渡口账簿原段\"}"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简短说明哪些沿用已有内容、哪些是这次的解释或建议、哪些仍未确定。说明留在稿外，不写入正式人物或关系资料，不能代替材料引用或作者决定。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确实需要作者现在决定这一稿，且本次允许随稿确认时才填 true。要一起比较或分别选择的多份稿先逐份交齐，再对实际原件发起所需问答。"
        }
      },
      "required": [
        "character_ref",
        "changes",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "character_ref": "C3",
  "changes": {
    "summary": "周伯在渡口管了三十年账。沈砚来问旧事，他只取出那一年的渡船簿，把其余几本压在胳膊底下。"
  },
  "used_materials": [
    "M1",
    "M2"
  ],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_existing_character_profile",
      "summary": "已为周伯交付补传稿，没有另建人物或改动正式档案。",
      "status": "delivered",
      "artifact_ref": "D11",
      "title": "周伯小传稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O28",
  "budget_after": null
}
```

</details>

<a id="tool-19"></a>

### T19　10C-1 提交新关系稿

[10C-1 提交新关系稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3076)

本例条件　已核双方，提出一层新关系

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_new_relationship",
    "description": "给两个已认准的人物提出一层可以单独成立的关系。可以把书中已有依据的关系首次整理成稿，也可以在委托内提出新设想。两人原有的其他关系照旧。\n双方身份清楚，需要单独交付这层关系时使用。同一层已有正式记录，原来记错用关系纠正，后来改变用关系演变。没查到旧记录，先看查过的范围。只想写一场戏、核对称呼或讨论感情时不用交关系稿。\n核对双方和已有关系，写清各自的角色。按需要补充成立时间、限制和公开说法。区分已有依据与新构想。一次授艺不能直接认定拜师，一方动情不能直接认定相爱。读者第一次看见这层关系时，它可能早已成立。\n核对稿中两个人、角色方向、新增的关系、成立范围和依据。已交稿只说明这份提议可供审阅。不能据此声称正式关系已建立、双方已知情或相关情节已经写进书里。\n每次只交一份能让作者单独取舍的稿。只想讨论、查证或整理已有言行时不交提案。只用本书本次提供且仍有效的目标和材料。分清作者已定、书中已写、你的解释和这次新拟的内容，保留限定、否定与留白。用正文作依据先读有关原文。要求逐字保留作者文字时走原文登记。\n沿指定稿修改时先读准那一版，保留作者手改和未要求改变的内容。只看稿就交稿。确需作者决定时才请求确认，已有问题或明确决定不要重复询问。交稿不代表已经入书。根据实际回执说明结果，目标或依据失效就重查，结果未知先查原件，不要重复提交或改换对象。\ndelivered 表示已交付一份稿，reused 表示沿用已有原件，no_change 表示没有产生新变更。先看目标、稿件引用和实际改动。只有另有确认题回执时才说明正在等待作者，只有正式处置成功的回执才说明已经生效。not_done 按原因补查或改正，unknown 先核实原记录。已经交稿但未能提问时保留这份稿，不要再交一份。\n本次只交稿，request_confirmation 填 false，不传 after_answer。",
    "parameters": {
      "type": "object",
      "properties": {
        "changes": {
          "type": "object",
          "properties": {
            "label": {
              "type": "string",
              "minLength": 1,
              "description": "写这一层关系的具体名称，如“师徒”“护送盟友”。隐瞒对象和公开说法另写。"
            },
            "roles": {
              "type": "array",
              "minItems": 2,
              "items": {
                "type": "object",
                "properties": {
                  "character_ref": {
                    "type": "string",
                    "enum": [
                      "C8",
                      "C3"
                    ],
                    "description": "选已核实的这个人。姓名、称呼、原文片段和人物稿号都不能代替人物引用。 本次可选（数据）{\"C8\":\"领船人\",\"C3\":\"押货人\"}"
                  },
                  "role": {
                    "type": "string",
                    "minLength": 1,
                    "description": "写这个人在本层关系中的角色，如“师父”“徒弟”。单方爱慕可以写“爱慕者”和“被爱慕者”，不替对方回应。"
                  }
                },
                "required": [
                  "character_ref",
                  "role"
                ],
                "additionalProperties": false
              },
              "maxItems": 2,
              "uniqueItems": true,
              "description": "分别写两个人及各自角色。只改一方的角色也带上另一方，保持原意。已有关系不能换人。"
            },
            "terms": {
              "type": "string",
              "minLength": 1,
              "description": "写适用事项、限制、例外或各自承担的责任。修改时写清改后仍适用的条件。"
            },
            "public_account": {
              "type": "string",
              "minLength": 1,
              "description": "写明在什么场合、向谁、用什么身份或说法。对外这样说，不能推定听者已经相信或知道实情。"
            }
          },
          "required": [
            "label",
            "roles"
          ],
          "additionalProperties": false,
          "minProperties": 1,
          "description": "首次提交写关系名称和双方角色。沿同一份新关系稿修改时只交改动，保留原来两个人和未改内容。"
        },
        "at_ref": {
          "type": "string",
          "enum": [
            "At8"
          ],
          "description": "有准确的成立时点才选。不要用首次出场、发现秘密或作者提出设想的时间代替。 本次可选（数据）{\"At8\":\"重新签押船单后\"}"
        },
        "when": {
          "type": "string",
          "minLength": 1,
          "description": "没有准确时点时，用故事中的事件、时段或条件说明何时成立。起点不明且无需补定时省略，不编日期。"
        },
        "used_materials": {
          "type": "array",
          "uniqueItems": true,
          "items": {
            "type": "string",
            "enum": [
              "M5"
            ]
          },
          "description": "只列本稿真正采用的材料，包括实际限制这份稿的取舍和留白。独立构思且未采用已有材料时填 []。人物、关系、原稿、章节或时点引用不能代替取材引用。 本次可选材料（数据）{\"M5\":\"船单与护送约定\"}"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简短说明哪些沿用已有内容、哪些是这次的解释或建议、哪些仍未确定。说明留在稿外，不写入正式人物或关系资料，不能代替材料引用或作者决定。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确实需要作者现在决定这一稿，且本次允许随稿确认时才填 true。要一起比较或分别选择的多份稿先逐份交齐，再对实际原件发起所需问答。"
        }
      },
      "required": [
        "changes",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false,
      "not": {
        "required": [
          "at_ref",
          "when"
        ]
      }
    }
  }
}
```

**调用参数示例**

```json
{
  "changes": {
    "label": "护送盟友",
    "roles": [
      {
        "character_ref": "C8",
        "role": "领船人"
      },
      {
        "character_ref": "C3",
        "role": "押货人"
      }
    ],
    "terms": "两人只在这趟护送中互保。",
    "public_account": "在渡口只以东家和账房相称。"
  },
  "when": "双方在船单上签押后",
  "proposal_note": "沿用已有护送安排。秘密结盟和渡口的掩饰身份是新建议。",
  "used_materials": [
    "M5"
  ],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_new_relationship",
      "summary": "已交付护送盟友关系稿，原人物和正式关系未改。",
      "status": "delivered",
      "artifact_ref": "D12",
      "title": "护送盟友",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O29",
  "budget_after": null
}
```

</details>

<a id="tool-20"></a>

### T20　10C-2 提交关系纠正稿

[10C-2 提交关系纠正稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3118)

本例条件　纠正盟约当时的记载

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_relationship_correction",
    "description": "提议纠正一项对当时情况的错误认定。可以改正其中写错的内容，也可以撤下整项误认。纠正记录不会给故事增加一次关系变化。\n已读到需要纠正的正式关系记录，原来记错或作者要追溯改定时使用。原来成立、后来才改变，用关系演变。自己理解错了就改正解读。某段话认错了人，先纠正该处归属。若只改未采用的关系稿，沿原稿修改。\n对照原记录、出处和作者的取舍，认准双方、关系层及需要纠正的那一项。改错一处就保留其余内容。整项都不成立才撤下。只误记了一次解盟，就只选那次解盟，保留原盟约。证据减少不等于原认定必然错误。旧正文若有冲突，指出具体差异，不顺带改写。\n核对原认定、拟改内容或拟撤下的范围，以及仍然保留的事实。撤下误记的盟约不等于两人后来解盟，也不说明两人是敌人。撤下误记的解盟不证明此后一直结盟。原文、其他名分和独立依据各自保留。\n每次只交一份能让作者单独取舍的稿。只想讨论、查证或整理已有言行时不交提案。只用本书本次提供且仍有效的目标和材料。分清作者已定、书中已写、你的解释和这次新拟的内容，保留限定、否定与留白。用正文作依据先读有关原文。要求逐字保留作者文字时走原文登记。\n沿指定稿修改时先读准那一版，保留作者手改和未要求改变的内容。只看稿就交稿。确需作者决定时才请求确认，已有问题或明确决定不要重复询问。交稿不代表已经入书。根据实际回执说明结果，目标或依据失效就重查，结果未知先查原件，不要重复提交或改换对象。\ndelivered 表示已交付一份稿，reused 表示沿用已有原件，no_change 表示没有产生新变更。先看目标、稿件引用和实际改动。只有另有确认题回执时才说明正在等待作者，只有正式处置成功的回执才说明已经生效。not_done 按原因补查或改正，unknown 先核实原记录。已经交稿但未能提问时保留这份稿，不要再交一份。\n本次只交稿，request_confirmation 填 false，不传 after_answer。",
    "parameters": {
      "type": "object",
      "properties": {
        "relationship_ref": {
          "type": "string",
          "enum": [
            "L7"
          ],
          "description": "选要纠正的原认定。看清范围是整层关系、某个阶段还是某次转折。只错了一次转折时不能选整层关系。 本次可选（数据）{\"L7\":\"已读 · 护送盟约\"}"
        },
        "operation": {
          "type": "string",
          "enum": [
            "correct",
            "retract"
          ],
          "description": "correct 改正所选记录中写错的部分。retract 撤下整项误认，只影响所选认定，不填改后内容或时间。"
        },
        "changes": {
          "type": "object",
          "properties": {
            "label": {
              "type": "string",
              "minLength": 1,
              "description": "写这一层关系的具体名称，如“师徒”“护送盟友”。隐瞒对象和公开说法另写。"
            },
            "roles": {
              "type": "array",
              "minItems": 2,
              "items": {
                "type": "object",
                "properties": {
                  "character_ref": {
                    "type": "string",
                    "enum": [
                      "C8",
                      "C3"
                    ],
                    "description": "选已核实的这个人。姓名、称呼、原文片段和人物稿号都不能代替人物引用。 本次可选（数据）{\"C8\":\"领船人\",\"C3\":\"押货人\"}"
                  },
                  "role": {
                    "type": "string",
                    "minLength": 1,
                    "description": "写这个人在本层关系中的角色，如“师父”“徒弟”。单方爱慕可以写“爱慕者”和“被爱慕者”，不替对方回应。"
                  }
                },
                "required": [
                  "character_ref",
                  "role"
                ],
                "additionalProperties": false
              },
              "maxItems": 2,
              "uniqueItems": true,
              "description": "分别写两个人及各自角色。只改一方的角色也带上另一方，保持原意。已有关系不能换人。"
            },
            "terms": {
              "type": "string",
              "minLength": 1,
              "description": "写适用事项、限制、例外或各自承担的责任。修改时写清改后仍适用的条件。"
            },
            "public_account": {
              "type": "string",
              "minLength": 1,
              "description": "写明在什么场合、向谁、用什么身份或说法。对外这样说，不能推定听者已经相信或知道实情。"
            }
          },
          "additionalProperties": false,
          "minProperties": 1,
          "description": "只写需要纠正的字段，保留当时成立的内容。写反角色可改正双方分工，不能换成另一个人。"
        },
        "at_ref": {
          "type": "string",
          "enum": [
            "At8"
          ],
          "description": "核对要改的是成立、变化还是结束时间，选原本应记的故事时点。 本次可选（数据）{\"At8\":\"重新签押船单后\"}"
        },
        "when": {
          "type": "string",
          "minLength": 1,
          "description": "没有准确时点时，写原本应记的时段、事件或条件。只知道先后，就保留这个限度。"
        },
        "used_materials": {
          "type": "array",
          "uniqueItems": true,
          "items": {
            "type": "string",
            "enum": [
              "M6"
            ]
          },
          "description": "只列本稿真正采用的材料，包括实际限制这份稿的取舍和留白。独立构思且未采用已有材料时填 []。人物、关系、原稿、章节或时点引用不能代替取材引用。 本次可选材料（数据）{\"M6\":\"原盟约所指的护送范围\"}"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简短说明哪些沿用已有内容、哪些是这次的解释或建议、哪些仍未确定。说明留在稿外，不写入正式人物或关系资料，不能代替材料引用或作者决定。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确实需要作者现在决定这一稿，且本次允许随稿确认时才填 true。要一起比较或分别选择的多份稿先逐份交齐，再对实际原件发起所需问答。"
        }
      },
      "required": [
        "relationship_ref",
        "operation",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false,
      "not": {
        "required": [
          "at_ref",
          "when"
        ]
      },
      "oneOf": [
        {
          "properties": {
            "operation": {
              "enum": [
                "correct"
              ]
            }
          },
          "anyOf": [
            {
              "required": [
                "changes"
              ]
            },
            {
              "required": [
                "at_ref"
              ]
            },
            {
              "required": [
                "when"
              ]
            }
          ]
        },
        {
          "properties": {
            "operation": {
              "enum": [
                "retract"
              ]
            }
          },
          "not": {
            "anyOf": [
              {
                "required": [
                  "changes"
                ]
              },
              {
                "required": [
                  "at_ref"
                ]
              },
              {
                "required": [
                  "when"
                ]
              }
            ]
          }
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "relationship_ref": "L7",
  "operation": "correct",
  "changes": {
    "terms": "两人只约定共同护送船队，不参与彼此经营。"
  },
  "used_materials": [
    "M6"
  ],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_relationship_correction",
      "summary": "修订范围是原盟约的条款。稿件已交付，正式盟约未变。",
      "status": "delivered",
      "artifact_ref": "D13",
      "title": "护送盟约纠正稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O30",
  "budget_after": null
}
```

</details>

<a id="tool-21"></a>

### T21　10C-3 提交关系演变稿

[10C-3 提交关系演变稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3174)

本例条件　对外说法后来变化

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_relationship_change",
    "description": "为原先成立的一层关系拟一次变化或结束。写清从何时起有何不同，让作者能对照变化前后的情况。\n已读准原关系，需要单独提出一次故事中的转折时使用。原认定有误时用关系纠正。另添一层独立关系时用新关系稿。只想安排剧情或写一场决裂时不用交关系稿。有人得知真相或改变看法，也不能据此认定双方关系已经改变。\n选准关系和变化前的阶段。说明从哪件事之后或什么条件下开始变化，再写此后改变的部分。只改对外说法就保留真实名分。只有提议结束这层关系时才选 end。保留早先的历史、其他关系和未了责任。把已经发生的转折与这次提议的安排分开。\n核对变化前的关系、分界、此后延续或结束的内容。交出演变稿不表示转折已经发生。结束一层关系不会抹去过去，也不会自动解除其他责任、改变人物所知或改写正文。\n每次只交一份能让作者单独取舍的稿。只想讨论、查证或整理已有言行时不交提案。只用本书本次提供且仍有效的目标和材料。分清作者已定、书中已写、你的解释和这次新拟的内容，保留限定、否定与留白。用正文作依据先读有关原文。要求逐字保留作者文字时走原文登记。\n沿指定稿修改时先读准那一版，保留作者手改和未要求改变的内容。只看稿就交稿。确需作者决定时才请求确认，已有问题或明确决定不要重复询问。交稿不代表已经入书。根据实际回执说明结果，目标或依据失效就重查，结果未知先查原件，不要重复提交或改换对象。\ndelivered 表示已交付一份稿，reused 表示沿用已有原件，no_change 表示没有产生新变更。先看目标、稿件引用和实际改动。只有另有确认题回执时才说明正在等待作者，只有正式处置成功的回执才说明已经生效。not_done 按原因补查或改正，unknown 先核实原记录。已经交稿但未能提问时保留这份稿，不要再交一份。\n本次只交稿，request_confirmation 填 false，不传 after_answer。",
    "parameters": {
      "type": "object",
      "properties": {
        "relationship_ref": {
          "type": "string",
          "enum": [
            "L7"
          ],
          "description": "选这次发生变化的关系及原阶段。解盟只选盟约，不能同时解除师徒名分。 本次可选（数据）{\"L7\":\"护送盟约 · 旧约阶段\"}"
        },
        "operation": {
          "type": "string",
          "enum": [
            "change",
            "end"
          ],
          "description": "change 让同一层关系进入新阶段。end 从指定分界起结束这层关系，保留以前的历史，不填改后内容。"
        },
        "changes": {
          "type": "object",
          "properties": {
            "label": {
              "type": "string",
              "minLength": 1,
              "description": "写这一层关系的具体名称，如“师徒”“护送盟友”。隐瞒对象和公开说法另写。"
            },
            "roles": {
              "type": "array",
              "minItems": 2,
              "items": {
                "type": "object",
                "properties": {
                  "character_ref": {
                    "type": "string",
                    "enum": [
                      "C8",
                      "C3"
                    ],
                    "description": "选已核实的这个人。姓名、称呼、原文片段和人物稿号都不能代替人物引用。 本次可选（数据）{\"C8\":\"领船人\",\"C3\":\"押货人\"}"
                  },
                  "role": {
                    "type": "string",
                    "minLength": 1,
                    "description": "写这个人在本层关系中的角色，如“师父”“徒弟”。单方爱慕可以写“爱慕者”和“被爱慕者”，不替对方回应。"
                  }
                },
                "required": [
                  "character_ref",
                  "role"
                ],
                "additionalProperties": false
              },
              "maxItems": 2,
              "uniqueItems": true,
              "description": "分别写两个人及各自角色。只改一方的角色也带上另一方，保持原意。已有关系不能换人。"
            },
            "terms": {
              "type": "string",
              "minLength": 1,
              "description": "写适用事项、限制、例外或各自承担的责任。修改时写清改后仍适用的条件。"
            },
            "public_account": {
              "type": "string",
              "minLength": 1,
              "description": "写明在什么场合、向谁、用什么身份或说法。对外这样说，不能推定听者已经相信或知道实情。"
            }
          },
          "additionalProperties": false,
          "minProperties": 1,
          "description": "只写此后发生变化的部分。恢复原约时写明恢复哪些约定。只改公开身份时只写新的对外说法。"
        },
        "at_ref": {
          "type": "string",
          "enum": [
            "At8"
          ],
          "description": "选能标清变化前后的故事时点。不要把作者改稿、读者得知或旁人听说的时间当成变化时间。 本次可选（数据）{\"At8\":\"重新签押船单后\"}"
        },
        "when": {
          "type": "string",
          "minLength": 1,
          "description": "没有准确时点时，写清从哪件事之后或哪个条件满足时起改变。尚未发生的条件保持为条件。"
        },
        "used_materials": {
          "type": "array",
          "uniqueItems": true,
          "items": {
            "type": "string",
            "enum": [
              "M11"
            ]
          },
          "description": "只列本稿真正采用的材料，包括实际限制这份稿的取舍和留白。独立构思且未采用已有材料时填 []。人物、关系、原稿、章节或时点引用不能代替取材引用。 本次可选材料（数据）{\"M11\":\"渡口摔杯原段\"}"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简短说明哪些沿用已有内容、哪些是这次的解释或建议、哪些仍未确定。说明留在稿外，不写入正式人物或关系资料，不能代替材料引用或作者决定。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确实需要作者现在决定这一稿，且本次允许随稿确认时才填 true。要一起比较或分别选择的多份稿先逐份交齐，再对实际原件发起所需问答。"
        }
      },
      "required": [
        "relationship_ref",
        "operation",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false,
      "allOf": [
        {
          "oneOf": [
            {
              "required": [
                "at_ref"
              ]
            },
            {
              "required": [
                "when"
              ]
            }
          ]
        },
        {
          "oneOf": [
            {
              "properties": {
                "operation": {
                  "enum": [
                    "change"
                  ]
                }
              },
              "required": [
                "changes"
              ]
            },
            {
              "properties": {
                "operation": {
                  "enum": [
                    "end"
                  ]
                }
              },
              "not": {
                "required": [
                  "changes"
                ]
              }
            }
          ]
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "relationship_ref": "L7",
  "operation": "change",
  "when": "两人在渡口当众摔杯后",
  "changes": {
    "public_account": "在追兵面前，两人声称盟约已断。"
  },
  "used_materials": [
    "M11"
  ],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_relationship_change",
      "summary": "已交付此后对外说法的变化稿。此前阶段及真实盟约未因此改变。",
      "status": "delivered",
      "artifact_ref": "D14",
      "title": "渡口摔杯后的盟约",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O31",
  "budget_after": null
}
```

</details>

<a id="tool-22"></a>

### T22　13 整理一处人物言行

[13 整理一处人物言行](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3287)

本例条件　按同页原文整理一处言行

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "record_character_passage",
    "description": "从已读的正式正文中留下一处值得回查的人物言行，附一句简短概括。以后可以从这条整理找到当时的原文和必要的称呼依据。\n原文足以辨明所指，且作者要求整理或你判断对后续创作有用时使用。人物可以没有小传。只见姓名、检索摘要、试稿或未来安排时不提交。已有这一处记录时，归错人就纠正归属，概括失真就更正概括。\n从同一次读章返回的一页中选完整言行段。段中没有该人物的称呼时，再选同页的称呼依据段，读清两段之间的语境。不能凭同名或相邻认人。用原称概括此人做了什么、经历了什么或听谁说了什么。保留否定、条件和进展，不把转述当亲见、打算当完成，也不补写动机。\n成功只表示这一处已有可回查的整理。原文中的称呼不证明正式身份或长期别名，一处整理也不代表全章经历齐全。已被否定的归属不能换个说法重新添加。\n一次只处理一处人物言行。只用本书本次提供且仍有效的引用，分清原文、AI 整理和作者纠正。只查资料或只需改正自己的回答时，不改整理记录。不要借整理改正文、人物档案、正式关系或全书设定。\n按实际回执说明改了哪一处、什么仍未确定。没有变化就不要重复提交。依据已变先重读，结果未知先回查。后续写稿用到这处经历时，核对当前原文和作者对该处的纠正。",
    "parameters": {
      "type": "object",
      "properties": {
        "observation_ref": {
          "type": "string",
          "enum": [
            "O4"
          ],
          "description": "选本次已读、仍有效的 read_chapter 正文页。搜索片段、章号和续读标记都不能代替。 本次可选（数据）{\"O4\":\"第四章 · 取银子原段和称呼依据\"}"
        },
        "segment_ref": {
          "type": "string",
          "enum": [
            "t4"
          ],
          "description": "选实际言行所在的完整 text 段，不选标题、分隔或只返回一部分的段落。 本次可选（数据）{\"t4\":\"弟弟回屋取银子的段落\"}"
        },
        "name": {
          "type": "string",
          "minLength": 1,
          "description": "照原文填写能指明这个人的姓名或称呼。不要填人物编号、单独的代词或推测的真名。"
        },
        "name_ref": {
          "type": "string",
          "enum": [
            "t2"
          ],
          "description": "选同一页中出现该称呼并能说明所指的完整文字段。言行段已有这个称呼时省略。证据不足就先不记。 本次可选（数据）{\"t2\":\"称呼依据\"}"
        },
        "event": {
          "type": "string",
          "minLength": 1,
          "description": "用一句话概括这个人在这一处的经历。分清谁说、谁听、谁做，以及事情到了哪一步。原句由应用保留。"
        }
      },
      "required": [
        "observation_ref",
        "segment_ref",
        "name",
        "event"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "observation_ref": "O4",
  "segment_ref": "t4",
  "name": "弟弟",
  "event": "弟弟从跑堂的口中听说姐姐当了镯子，随后回屋取出积蓄。"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "record_character_passage",
      "summary": "第四章这一处言行已整理。原文未改。",
      "status": "recorded",
      "target_ref": "E1",
      "event": "弟弟从跑堂的口中听说姐姐当了镯子，随后回屋取出积蓄。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O32",
  "budget_after": null
}
```

</details>

<a id="tool-23"></a>

### T23　14A 撤下 AI 的一处错误归属

[14A 撤下 AI 的一处错误归属](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3329)

本例条件　有据撤下 AI 的错误归属

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "retract_ai_attribution",
    "description": "根据当前正文撤下 AI 认错人的一处归属。只排除这次误认，不指定替代人物。\n已查到仍有效的 AI 归属，并从同版原文和必要上下文查明归错了人时使用。只有疑问、没查到证据或人物同名都不足以撤下。作者已明确裁定的归属不能自行推翻。本次作者明确纠正时，用 apply_author_attribution。人对、概括错时只改概括。\n在人物经历中选准那一处，回读对应章的言行段和原称呼依据，说明哪处文字推翻了原归属。不要猜一个人补上，也不要用新增选段绕过纠正。原文与作者判断有冲突时保留两者，说明具体差异。\n撤下成功后，这条归属不再作为该人的有效经历。原段、同段其他人的经历和其他同名处都保留。撤下不代表这个人没在场，也没有确认另一人。\n一次只处理一处人物言行。只用本书本次提供且仍有效的引用，分清原文、AI 整理和作者纠正。只查资料或只需改正自己的回答时，不改整理记录。不要借整理改正文、人物档案、正式关系或全书设定。\n按实际回执说明改了哪一处、什么仍未确定。没有变化就不要重复提交。依据已变先重读，结果未知先回查。后续写稿用到这处经历时，核对当前原文和作者对该处的纠正。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {
          "type": "string",
          "enum": [
            "E2"
          ],
          "description": "选 read_character_experiences 中认错人的那条有效记录的 ref。不要选人物、整章、正文段或已撤下的记录。 本次可选（数据）{\"E2\":\"跑堂 · 回屋取钱的归属\"}"
        },
        "chapter_observation_ref": {
          "type": "string",
          "enum": [
            "O4"
          ],
          "description": "选当前同一章的 read_chapter 正文页。该页要同时包含原言行段和原称呼依据段，两者可以是同一段。 本次可选（数据）{\"O4\":\"第四章 · 取银子原段和称呼依据\"}"
        },
        "correction": {
          "type": "string",
          "minLength": 1,
          "description": "简要说明原文哪里表明这次归错了人。只写能核实的依据，不把自己的解释冒充作者原话。"
        }
      },
      "required": [
        "target_ref",
        "chapter_observation_ref",
        "correction"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "E2",
  "chapter_observation_ref": "O4",
  "correction": "原文写的是弟弟回屋取出积蓄，跑堂的只说了听来的消息。"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "retract_ai_attribution",
      "summary": "已撤下这一处对跑堂的错误归属。没有指定替代人物。",
      "status": "retracted",
      "target_ref": "E2"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O33",
  "budget_after": null
}
```

</details>

<a id="tool-24"></a>

### T24　14B 按作者原话纠正一处归属

[14B 按作者原话纠正一处归属](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3363)

本例条件　按作者原句改指，不改原章

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "apply_author_attribution",
    "description": "把作者对一处已整理言行的明确纠正落实到那条归属。按原意撤下、改指或恢复，保留作者原话和书中原段。\n已经查到具体记录，本次作者明确说这处不属于谁、应当属于谁，或撤回原来的否定时使用。讨论可能性、试写要求、人物台词和你自己的推断都不能当作作者纠正。只要求改概括或正文时不用本工具。\n核对这一处的原称、当前归属、已撤下的归属和作者原话。只否定就只撤下。明确指出另一人就一次改指，即使正文没写出新称呼。作者明确撤回旧否定且没有其他有效替代时才恢复。已有替代人物时，作者再次改口要选现在有效的归属。保留否定、条件及范围，不把这一处扩展成全书别名或另记一份长期取舍。\n按回执区分撤下、改指和恢复。撤下不确认另一人。改指时旧归属撤下，新归属只对这一处有效。恢复只恢复所选归属。回查时分清原文称呼与作者指出的人，不能仅凭这次纠正就说新名字已写进正文。\n一次只处理一处人物言行。只用本书本次提供且仍有效的引用，分清原文、AI 整理和作者纠正。只查资料或只需改正自己的回答时，不改整理记录。不要借整理改正文、人物档案、正式关系或全书设定。\n按实际回执说明改了哪一处、什么仍未确定。没有变化就不要重复提交。依据已变先重读，结果未知先回查。后续写稿用到这处经历时，核对当前原文和作者对该处的纠正。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {
          "type": "string",
          "enum": [
            "E2"
          ],
          "description": "从 read_character_experiences 选择这处归属的 ref。有效归属看 passages，已撤下归属看 rejected_attributions。已有有效替代时不要从旧记录另起一条。 本次可选（数据）{\"E2\":\"第四章 · 回屋取钱\"}"
        },
        "operation": {
          "type": "string",
          "enum": [
            "retract",
            "replace"
          ],
          "description": "retract 只撤下所选归属。replace 按作者明确指出的人改指。"
        },
        "author_content_source_ref": {
          "type": "string",
          "enum": [
            "A1",
            "A2"
          ],
          "description": "选作者在本次委托中亲自作出这项纠正的发言。历史讨论或别人的转述不能代替。 本次可选（数据）{\"A1\":\"发言一\",\"A2\":\"发言二\"}"
        },
        "statement": {
          "type": "object",
          "properties": {
            "quote": {
              "type": "string",
              "minLength": 1,
              "description": "从所选作者发言中原样摘取，不改写。改指时包含新称呼和能说明纠正意图的上下文。"
            },
            "occurrence": {
              "type": "integer",
              "minimum": 1,
              "description": "这段引文在整条作者发言里第几次出现，从 1 开始，重叠也计入。"
            }
          },
          "required": [
            "quote"
          ],
          "additionalProperties": false,
          "minProperties": 1,
          "description": "选择足以说明这一处纠正的连续作者原话，保留否定、条件、地点及所指范围。"
        },
        "replacement_name": {
          "type": "string",
          "minLength": 1,
          "description": "从选中的纠正原话中原样取出新人物的姓名或称呼，只填称呼本身。不能填整句、动作、编号或自行推断的名字。"
        },
        "replacement_occurrence": {
          "type": "integer",
          "minimum": 1,
          "description": "新称呼在 statement.quote 内第几次出现，从 1 开始，重叠也计入。"
        }
      },
      "required": [
        "target_ref",
        "operation",
        "author_content_source_ref",
        "statement"
      ],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {
            "operation": {
              "enum": [
                "replace"
              ]
            }
          },
          "required": [
            "replacement_name"
          ]
        },
        {
          "properties": {
            "operation": {
              "enum": [
                "retract"
              ]
            }
          },
          "not": {
            "anyOf": [
              {
                "required": [
                  "replacement_name"
                ]
              },
              {
                "required": [
                  "replacement_occurrence"
                ]
              }
            ]
          }
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "E2",
  "operation": "replace",
  "author_content_source_ref": "A2",
  "statement": {
    "quote": "第四章回屋取钱的是许安，别算到跑堂的头上。"
  },
  "replacement_name": "许安"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "apply_author_attribution",
      "summary": "已按作者原话把这一处改指许安。原段和其他记录未改。",
      "target_ref": "E2",
      "status": "replaced",
      "name": "许安"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O34",
  "budget_after": null
}
```

</details>

<a id="tool-25"></a>

### T25　14C 更正一处 AI 言行概括

[14C 更正一处 AI 言行概括](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3420)

本例条件　更正单处 AI 归纳

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "correct_character_passage_summary",
    "description": "人物和出处都对，只有 AI 对这处言行的概括失真时，更正这一句话。保留原归属、原文、称呼依据和作者纠正。\n已读到明确可改的 AI 概括，并能从当前原文核实具体偏差时使用。显示在 event 里的文字也可能是作者原话，不能仅凭字段名修改。归属有误先处理归属，回查结果后再判断。只想润色、补故事、解释动机或修改作者原话时不用。\n对照原段、称呼依据和现行归属，用一句话写出修正后的完整概括。保留人物视角、消息来路、否定、条件和实际进展。只修正原文能支持的偏差，不把后文才知道的内容带回当时。不能借改概括换人，也不要撤下归属或重新选段。\n成功只表示这一处的 AI 概括已更正。人物归属、原段、作者原话及其他出处都没有改变。没有独立可改的 AI 概括时，可以据原文更正这次回答，不能声称已修改记录。\n一次只处理一处人物言行。只用本书本次提供且仍有效的引用，分清原文、AI 整理和作者纠正。只查资料或只需改正自己的回答时，不改整理记录。不要借整理改正文、人物档案、正式关系或全书设定。\n按实际回执说明改了哪一处、什么仍未确定。没有变化就不要重复提交。依据已变先重读，结果未知先回查。后续写稿用到这处经历时，核对当前原文和作者对该处的纠正。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {
          "type": "string",
          "enum": [
            "E1"
          ],
          "description": "选 read_character_experiences 中明确提供给本工具的那条记录的 ref。核对人物和当前概括，不能选作者纠正原话或已撤下的归属。 本次可选（数据）{\"E1\":\"取银子 · 可纠正的 AI 概括\"}"
        },
        "chapter_observation_ref": {
          "type": "string",
          "enum": [
            "O4"
          ],
          "description": "选已核读的同章当前正文页，包含原言行段及必要的称呼依据。不要用旧概括证明新概括。 本次可选（数据）{\"O4\":\"第四章 · 取银子原段和称呼依据\"}"
        },
        "event": {
          "type": "string",
          "minLength": 1,
          "description": "填修正后的完整一句话。写清当时实际发生到哪一步，不填修改理由、差异清单或作者未写的后果。"
        }
      },
      "required": [
        "target_ref",
        "chapter_observation_ref",
        "event"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "E1",
  "chapter_observation_ref": "O4",
  "event": "弟弟从跑堂的口中听说姐姐当了镯子，随后回屋取出积蓄。"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "correct_character_passage_summary",
      "summary": "已改正这处言行的 AI 概括。原文和归属未变。",
      "target_ref": "E1",
      "status": "corrected",
      "event": "弟弟从跑堂的口中听说姐姐当了镯子，随后回屋取出积蓄。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O35",
  "budget_after": null
}
```

</details>

<a id="tool-26"></a>

### T26　09G 查阅世界规则

[09G 查阅世界规则](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3630)

本例条件　按当前原条查夜禁令

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_world_rules",
    "description": "查本书当前已确认的世界规则，核对完整条文、适用条件、限制、例外和后果。\n作者要核对正式条文，或写作、回改、审读、拟规则稿时依据不足，就用本工具。已有完整有效的依据可直接用。核实实际事件、人物所知、作者取舍、写法要求或未采用稿，查相应原件。\n浏览传 {}。按本次可用的条件查找，同名先核原文和出处。分清做不到、不准做、通常不做和人物以为做不到。回写旧事另核当时施行的规定。有人违令不证明规则失效。\nfacts 列出查到的条目，ref 用于定位，完整条文看 data.content。data.summary 和 data.tags 只帮助查找。按版本和覆盖范围使用，局部未命中不能推断全书没有。续读只传上页 next_cursor 作为 cursor。辅助分项只用同版已核实的部分。分项缺失、待核或与条文冲突时，以正式条文为准。原文足够就继续写，不等整理，不用失效值计算。查阅不改变作品或授予替换权。",
    "parameters": {
      "type": "object",
      "properties": {
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "填规则标题、条文或标签中可能出现的一个词句。没命中可换词或浏览。"
        },
        "target_ref": {
          "type": "string",
          "enum": [
            "R7"
          ],
          "description": "从本次提供的规则 ref 中选一条。不要填标题、章号、取材引用或稿件引用。 本次可选（数据）{\"R7\":\"东渡口夜禁令\"}"
        }
      },
      "additionalProperties": false,
      "oneOf": [
        {
          "not": {
            "required": [
              "target_ref"
            ]
          }
        },
        {
          "required": [
            "target_ref"
          ],
          "maxProperties": 1
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "R7"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_world_rules",
      "summary": "读到东渡口夜禁令的正式条文。",
      "facts": [
        {
          "ref": "R7",
          "data": {
            "type": "WORLD_RULE",
            "scope": "WORK",
            "summary": "东渡口夜禁令",
            "content": "新令施行后，东渡口二更至天亮不得载客，持县署急救牌者除外。违者经查实罚船主三日船钱。",
            "tags": [
              "东渡口",
              "夜禁"
            ]
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "R7"
      }
    ],
    "versions": {
      "R7": "v1"
    },
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O36",
  "budget_after": null
}
```

</details>

<a id="tool-27"></a>

### T27　11A 提交新增世界规则稿

[11A 提交新增世界规则稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3686)

本例条件　新增一条未有的规则

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_new_world_rule",
    "description": "给作者一份可以单独审阅的新世界规则稿。原有规则继续保留。\n需要提出一条可独立成立的新规律、制度或风俗约定时使用。只讨论、查证或写一场戏时不用。可以从已有材料提炼，也可以按委托为尚未写出的世界构思。普通背景、一次事件、人物传闻或写法要求不自动成为规则。改同一条正式规则时不要用新增。\n先辨清已有依据和新设想。把本次要确定的内容写成一条完整条文，写清已知的适用对象、条件、后果、代价和例外，保留否定和留白。不为凑齐分项补设数值或原因。\n只用本书本次有效的目标和材料。引用正文先读原章。作者要求逐字保留时走原文登记。沿稿先读准指定版本，保留作者手改。条文写全一次即可，不另抄分项。\n当前只交稿，填 false，不传 after_answer。\n核对所交的新条文、稿件引用和实际依据。交稿不会使规则生效，也不会改动原章、已有规则或人物认知。\ndelivered 表示已交稿，reused 表示沿用已有原件，no_change 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。not_done 按原因补查或改正，unknown 先核实原记录，不直接重试。",
    "parameters": {
      "type": "object",
      "properties": {
        "title": {
          "type": "string",
          "minLength": 1,
          "description": "用便于辨认的短标题说明这条规则管什么。"
        },
        "content": {
          "type": "string",
          "minLength": 1,
          "description": "写一条可独立阅读的完整规则。区分客观规律、明文规定和惯常做法，说明和备选留在稿外。"
        },
        "tags": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "string",
            "minLength": 1
          },
          "uniqueItems": true,
          "description": "只选有助于检索的词。标签不能代替条文中的对象、地域和时期。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "只列真正用于本稿的材料。只读未用不选，正式修改目标和底稿另列。没有另用材料填 []。 本次没有可选材料。"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简述原有依据、本次新意、留白或对旧章的影响。说明不随条文入书。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。多稿比较先交齐，已有明确决定不重复问。"
        }
      },
      "required": [
        "content",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "title": "渡船乘客名册",
  "content": "东渡口的船主须在每次载客离岸前登记乘客姓名。",
  "tags": [
    "渡船",
    "名册"
  ],
  "used_materials": [],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_new_world_rule",
      "summary": "渡船乘客名册规则稿已交付，未使规则正式生效。",
      "status": "delivered",
      "artifact_ref": "D15",
      "title": "渡船乘客名册",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O37",
  "budget_after": null
}
```

</details>

<a id="tool-28"></a>

### T28　11B 提交世界规则替换稿

[11B 提交世界规则替换稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3728)

本例条件　更改指定夜禁令，不覆盖其他规则

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_world_rule_replacement",
    "description": "给作者一份完整替换稿，只改本书一条已确认世界规则的内容，供作者对照新旧条文。\n作者明确要改定原规则，且本次已读齐同一有效版本、原规则列在可替换目标中时使用。不要用替换处理一次通融、人物违规、故事中后来变法、独立新增或整条撤下。只改待审稿时沿指定原稿办理。\n核准要改的原句。若查证后仍分不清是改正原设定还是从某时起改制，且会影响旧事，只问清这一点。即使只改一个词也交完整新稿，保留未改的对象、时地、条件、代价和例外。目标不明或失效就重查，不能改走新增。旧章如受影响可指出，不顺带改写。\n只用本书本次有效的目标和材料。引用正文先读原章。作者要求逐字保留时走原文登记。沿稿先读准指定版本，保留作者手改。条文写全一次即可，不另抄分项。\n当前只交稿，填 false，不传 after_answer。\n核对原规则、原内容、完整新稿及稿件引用。交稿后原规则仍有效。只有正式替换成功的回执才能说明新版已生效。旧稿、旧分项和旧计算不能覆盖新版，规则换版也不表示旧章已经改写。\ndelivered 表示已交稿，reused 表示沿用已有原件，no_change 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。not_done 按原因补查或改正，unknown 先核实原记录，不直接重试。",
    "parameters": {
      "type": "object",
      "properties": {
        "replacement": {
          "type": "string",
          "enum": [
            "R7"
          ],
          "description": "从本工具当次列出的目标中选原规则，核准原文。不能只看同名标题，也不要填取材引用、底稿引用或旧会话的编号。 本次可选（数据）{\"R7\":\"东渡口夜禁令 · 已读原条\"}"
        },
        "content": {
          "type": "string",
          "minLength": 1,
          "description": "填替换后的整条规则，保留作者未要求改变的内容。不要只写差异、修改命令、理由或省略号。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "只列真正用于本稿的材料。只读未用不选，正式修改目标和底稿另列。没有另用材料填 []。 本次没有可选材料。"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简述原有依据、本次新意、留白或对旧章的影响。说明不随条文入书。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。多稿比较先交齐，已有明确决定不重复问。"
        }
      },
      "required": [
        "replacement",
        "content",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "replacement": "R7",
  "content": "新令施行后，东渡口三更至天亮不得载客，持县署急救牌者除外。违者经查实罚船主三日船钱。",
  "used_materials": [],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_world_rule_replacement",
      "summary": "已交付原夜禁令的替换稿，原类别和范围不变。正式条文未改。",
      "status": "delivered",
      "artifact_ref": "D16",
      "title": "东渡口夜禁令替换稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O38",
  "budget_after": null
}
```

</details>

<a id="tool-29"></a>

### T29　09H 查阅全书写作要求

[09H 查阅全书写作要求](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L3996)

本例条件　只读已定风格条文

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_writing_rules",
    "description": "查本书当前已确认的风格规则和创作约束，弄清全书怎样写、哪些情节手段受到限制。\n作者要核对正式要求，或写作、改稿、审读、拟定新要求时依据不足，就用本工具。已有完整有效的依据可直接用。整体文风查作品概况，局部要求看当前委托、所指原稿和作者取舍，世界规律另查。\n传 {} 合查两类，不确定类别时先合查。按当前提供的条件缩小范围，同名先核条文和出处。先看这条要求是否适用于眼前的人物、场景和稿件。相容要求一起遵守。对同一问题，依次参考有效反馈、局部委托、上层委托、长期偏好和样本。局部例外只限指定范围，不能用含糊反馈推翻明确限制。确有冲突，查证后仍影响本次写法且需要作者决定时，只问这一处。\nfacts 逐条列出结果，ref 用于定位。data.type 中 STYLE_RULE 管表达，CONSTRAINT 管内容取舍。读 data.content 核原意，data.summary 和 data.tags 只帮助查找。按版本和覆盖范围使用。局部没找到不能推断全书没有，档案为空也要遵守适用的作者要求。续读只传 cursor，值取上页的 next_cursor。查阅不授权改写或采用。",
    "parameters": {
      "type": "object",
      "properties": {
        "rule_type": {
          "type": "string",
          "enum": [
            "STYLE_RULE",
            "CONSTRAINT"
          ],
          "description": "只看一种时选对应类别。省略就合查两类。"
        },
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "填标题、条文或标签中可能出现的一个词句。可同时限定类别。没命中可换词或浏览。"
        },
        "target_ref": {
          "type": "string",
          "enum": [
            "W2"
          ],
          "description": "选本工具提供的 ref，不要用标题、稿件或取材引用代替。 本次可选（数据）{\"W2\":\"全书写作要求\"}"
        }
      },
      "additionalProperties": false,
      "oneOf": [
        {
          "not": {
            "required": [
              "target_ref"
            ]
          }
        },
        {
          "required": [
            "target_ref"
          ],
          "maxProperties": 1
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "rule_type": "STYLE_RULE"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_writing_rules",
      "summary": "本页核到一条全书风格要求，未查创作约束。",
      "facts": [
        {
          "ref": "W2",
          "data": {
            "type": "STYLE_RULE",
            "content": "人物少解释，心事落在手上的活里。"
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "W2"
      }
    ],
    "versions": {
      "W2": "v1"
    },
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O39",
  "budget_after": null
}
```

</details>

<a id="tool-30"></a>

### T30　11C 提交新增全书风格规则稿

[11C 提交新增全书风格规则稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4059)

本例条件　拟新增表达规则

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_style_rule",
    "description": "给作者一份可以单独审阅的全书表达规则稿，说明本书在什么情况下采用怎样的写法。\n需要为本书拟一条持续适用的叙述、视角、语言、节奏或对白写法时使用。只改本稿、试一种写法、参考样本或调整整体文风摘要时不用。若要拟定情节取舍或解决冲突的限制，用创作约束稿。\n写清适用情境、希望保留的表达、要避免的写法和已知例外。保留“尽量”“只在”等分寸。不要把一次润色、反复出现的写法或对一稿的认可推成长期偏好，也不要把“克制些”擅自改成字数或比例。\n先核已有要求和作者原话。已说定的持续要求沿作者取舍处理，除非另要规则稿，不重复提案。引用正文先读原章。作者要求逐字登记规则时走原文登记。沿稿先核指定版本，保留作者手改。每稿一条，不重复交付，不用新增代替修改或撤下。两项可分别决定时才分稿，作者要求一起决定时不拆开采用。\n当前只交稿，填 false，不传 after_answer。\n核对交付的是一条表达规则稿。交稿不改变作品概况、正式规则或正文，也不把样本中的人物、事实和其他写法带进本书。\ndelivered 表示已交稿，reused 表示沿用已有原件，no_change 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。not_done 按原因补查或改正，unknown 先核实原记录，不直接重试。",
    "parameters": {
      "type": "object",
      "properties": {
        "title": {
          "type": "string",
          "minLength": 1,
          "description": "用短标题说明这条要求管什么。"
        },
        "content": {
          "type": "string",
          "minLength": 1,
          "description": "写成可独立阅读的全书表达要求，保留条件和例外。说明与备选留在稿外。"
        },
        "tags": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "string",
            "minLength": 1
          },
          "uniqueItems": true,
          "description": "只填有助于查找的词。标签不能代替条文中的范围或例外。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "只列真正用于本稿的材料。读过但未用的不选，指定底稿另列。没有另用材料填 []。 本次没有可选材料。"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简述依据、建议、例外或影响，说明不随规则入书。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。多稿比较先交齐，已有明确决定不重复问。"
        }
      },
      "required": [
        "content",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "content": "全书写到钟响时，先写听者的反应，尽量不由旁白解释钟声的含义。",
  "used_materials": [],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_style_rule",
      "summary": "全书风格稿已交付，尚未写入正式作品。",
      "status": "delivered",
      "artifact_ref": "D30",
      "title": "全书风格稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O40",
  "budget_after": null
}
```

</details>

<a id="tool-31"></a>

### T31　11D 提交新增全书创作约束稿

[11D 提交新增全书创作约束稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4114)

本例条件　拟新增创作约束

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_writing_constraint",
    "description": "给作者一份可以单独审阅的全书创作约束稿，说明情节构思、内容取舍或冲突解决方式应守的边界。\n需要为本书拟一条持续适用的内容限制时使用。只限制怎么讲述，用风格规则稿。只讨论、试写或修改本稿时不用。世界里什么能发生、人物知道什么、这一章先不揭开什么，各按相应设定、经历或当前要求处理。\n写清限制的是哪类内容、做法或结果，保留适用条件、允许的做法和已知例外。例如禁止靠失忆解围，仍可允许人物失忆。不要把一次纠偏扩大为全书禁令，也不要借约束替作者决定谜底或结局。\n先核已有要求和作者原话。已说定的持续要求沿作者取舍处理，除非另要规则稿，不重复提案。引用正文先读原章。作者要求逐字登记规则时走原文登记。沿稿先核指定版本，保留作者手改。每稿一条，不重复交付，不用新增代替修改或撤下。两项可分别决定时才分稿，作者要求一起决定时不拆开采用。\n当前只交稿，填 false，不传 after_answer。\n核对交付的是一条创作约束稿。交稿不改变世界规律、人物经历、揭示安排或已写正文，也不说明已经查完所有受影响的章节。\ndelivered 表示已交稿，reused 表示沿用已有原件，no_change 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。not_done 按原因补查或改正，unknown 先核实原记录，不直接重试。",
    "parameters": {
      "type": "object",
      "properties": {
        "title": {
          "type": "string",
          "minLength": 1,
          "description": "用短标题说明这条要求管什么。"
        },
        "content": {
          "type": "string",
          "minLength": 1,
          "description": "写成可独立阅读的全书创作边界。明确限制到哪一步，不扩大原意，拟稿理由与备选留在稿外。"
        },
        "tags": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "string",
            "minLength": 1
          },
          "uniqueItems": true,
          "description": "只填有助于查找的词。标签不能代替条文中的范围或例外。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "只列真正用于本稿的材料。读过但未用的不选，指定底稿另列。没有另用材料填 []。 本次没有可选材料。"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简述依据、建议、例外或影响，说明不随规则入书。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。多稿比较先交齐，已有明确决定不重复问。"
        }
      },
      "required": [
        "content",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "content": "全书不得靠突然失忆免除人物已经作出的承诺。失忆可以发生，承诺带来的后果仍须处理。",
  "used_materials": [],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_writing_constraint",
      "summary": "全书创作约束稿已交付，尚未写入正式作品。",
      "status": "delivered",
      "artifact_ref": "D31",
      "title": "全书创作约束稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O41",
  "budget_after": null
}
```

</details>

<a id="tool-32"></a>

### T32　09I 查阅关键剧情事实

[09I 查阅关键剧情事实](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4239)

本例条件　定位正式记录的事实

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_plot_facts",
    "description": "查本书已单独确认的关键剧情事实，核对发生了什么、谁说过什么、事情到了哪一步。\n要查已留档的事实，或续写、回改、审读时需要核实这些记录，就用本工具。已有可靠依据可直接用。核原话、先后或当时的处境要回到相应原件。想知道留下了什么疑问，查阅伏笔与悬念。\n浏览传 {}。按词或按条目查找时，只填本次提供的一项条件。同名先核内容和出处。保留说话人、条件、否定和未确定的部分。说过不等于属实，答应不等于办完。分清作者已定但正文尚未展示的前史、已经写出的事和未来安排。回写旧章时另核当时谁已知情。\nfacts 只列本次查到的 PLOT_FACT 条目。ref 用于定位，读 data.content 核原意，data.summary 和 data.tags 只帮助查找。按版本和已读范围使用。未查到条目不能推断书里没发生，条目顺序也不能当作故事先后。有 next_cursor 时，续读只传 cursor。查阅不授权改写或采用。",
    "parameters": {
      "type": "object",
      "properties": {
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "填事实标题、内容或标签中可能出现的一个词句，按字面查找。没命中可换词或浏览。"
        },
        "target_ref": {
          "type": "string",
          "enum": [
            "F3"
          ],
          "description": "选本次可用的剧情事实 ref。不要填人名、章号、稿件引用或取材短引用。 本次可选（数据）{\"F3\":\"半袋谷种\"}"
        }
      },
      "additionalProperties": false,
      "oneOf": [
        {
          "not": {
            "required": [
              "target_ref"
            ]
          }
        },
        {
          "required": [
            "target_ref"
          ],
          "maxProperties": 1
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "F3"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_plot_facts",
      "summary": "查到一条已有剧情事实。",
      "facts": [
        {
          "ref": "F3",
          "data": {
            "content": "在集市上用零钱和半袋谷种买下这杆秤。",
            "type": "PLOT_FACT"
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "F3"
      }
    ],
    "versions": {
      "F3": "v1"
    },
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O42",
  "budget_after": null
}
```

</details>

<a id="tool-33"></a>

### T33　09J 查阅伏笔与悬念

[09J 查阅伏笔与悬念](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4287)

本例条件　定位现有未决悬念

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_foreshadowing",
    "description": "查本书已单独确认的伏笔与悬念，找回留下的线索、疑问、误导或读者期待，以及已说明的揭示安排。\n要查已有伏笔，或构思、续写、回改、审读时需要接续一条期待，就用本工具。近处的悬念能从原文直接接上就继续写。核实已经发生的事，查剧情事实或正式原文。\n浏览传 {}。按词或按条目查找时，只填本次提供的一项条件。先认准具体问题。同一件物品可以牵出几个问题。分清准备怎样写、正文给过什么、后文回应了什么。问是否回收时，按目标位置和阅读顺序对照前后原文，说明已回应和仍未定的部分。尊重揭示条件和有意留白，不自定期限。作者不再追踪也不能据此说已经回收。\nfacts 只列本次查到的 FORESHADOWING 条目。ref 用于定位，读 data.content 核原意，data.summary 和 data.tags 只帮助查找。按版本和已读范围使用。已留档不证明正文已埋设、谜底已定或已经回收。没查到条目也可能有原文铺垫。有 next_cursor 时，续读只传 cursor。查阅不改变进度或作品。",
    "parameters": {
      "type": "object",
      "properties": {
        "query": {
          "type": "string",
          "minLength": 1,
          "description": "填线索标题、内容或标签中可能出现的一个词句，按字面查找。没命中可换词或浏览。"
        },
        "target_ref": {
          "type": "string",
          "enum": [
            "H2"
          ],
          "description": "选本次可用的伏笔 ref。不要填剧情事实引用、章号、稿件引用或取材短引用。 本次可选（数据）{\"H2\":\"旧秤砣\"}"
        }
      },
      "additionalProperties": false,
      "oneOf": [
        {
          "not": {
            "required": [
              "target_ref"
            ]
          }
        },
        {
          "required": [
            "target_ref"
          ],
          "maxProperties": 1
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "H2"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_foreshadowing",
      "summary": "原主未确定，不能据条目断言悬念已解。",
      "facts": [
        {
          "ref": "H2",
          "data": {
            "content": "旧秤砣归谁，青衣女人没有说明。",
            "type": "FORESHADOWING"
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "H2"
      }
    ],
    "versions": {
      "H2": "v1"
    },
    "coverage": {
      "scope": "本次查询范围",
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O43",
  "budget_after": null
}
```

</details>

<a id="tool-34"></a>

### T34　12A 提交新增关键剧情事实稿

[12A 提交新增关键剧情事实稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4335)

本例条件　有正文依据的新增事实稿

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_plot_fact",
    "description": "给作者一份可以单独审阅的关键剧情事实稿，记录一件有依据、值得以后查回或纠正的事。\n确需新增一条独立事实记录时使用。只查证、回顾或续写，直接用有效原件。只整理某个人的一处言行，用人物经历整理。要留下未解的问题，用伏笔稿。\n一次只写一件事，写到依据能证明的那一步。保留当事人、说话人、关键细节和必要限定。传闻只能据实记为谁说过什么。记录作者说定但正文尚未呈现的前史时，标明来源和未呈现的部分。不要把计划、试稿、动机猜测或可能的谜底写成事实。依据不够，先查原件或说清缺口。\n核对本书已有资料和作者原话，依据够用就不重复查。声称正文已经写过，先读相关原章。作者已说定的取舍无需重复提案，除非另要独立稿。逐字登记走原文登记。修改未采用稿时先读准指定版本，保留作者手改。不要用新增代替修改或撤下正式条目。作者要求一起取舍时不拆开采用。\n只列真正用于本稿的有效材料短引用，底稿另列。至少选一项支持这件事的依据。\n当前只交稿，填 false，不传 after_answer。\n核对交付的是一条事实稿。交稿没有改原章，也没有确认传闻内容、创建伏笔或改变人物所知。\ndelivered 表示已交稿，reused 表示沿用已有原件，no_change 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。not_done 按原因补查或改正，unknown 先核实原记录，不直接重试。",
    "parameters": {
      "type": "object",
      "properties": {
        "title": {
          "type": "string",
          "minLength": 1,
          "description": "用短标题点明这件事。记录证词时点明是谁的说法。"
        },
        "content": {
          "type": "string",
          "minLength": 1,
          "description": "写成可独立阅读的一件事。写清实际进展、条件和未证实之处。关键限定放在事实稿里。"
        },
        "tags": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "string",
            "minLength": 1
          },
          "uniqueItems": true,
          "description": "只填便于找回这件事的词。标签不能证明人物身份或因果。"
        },
        "used_materials": {
          "type": "array",
          "uniqueItems": true,
          "items": {
            "type": "string",
            "enum": [
              "M3"
            ]
          },
          "description": "只列真正用于本稿的有效材料短引用，底稿另列。只有应用已明确绑定足以支持此事的作者原话且没另用材料时，才填 []。 本次可选材料（数据）{\"M3\":\"女客讲述报秤人姓韩的原段\"}",
          "minItems": 1
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简述为何值得单独保留或还有什么要查。说明不随条目入档。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。多稿比较先交齐，已有明确决定不重复问。"
        }
      },
      "required": [
        "content",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "title": "女客的说法",
  "content": "女客说报秤的人姓韩。这句话没有指明那人就是韩无忧。",
  "used_materials": [
    "M3"
  ],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_plot_fact",
      "summary": "关键剧情事实稿已交付，尚未写入正式作品。",
      "status": "delivered",
      "artifact_ref": "D34",
      "title": "关键剧情事实稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O44",
  "budget_after": null
}
```

</details>

<a id="tool-35"></a>

### T35　12B 提交新增伏笔稿

[12B 提交新增伏笔稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4396)

本例条件　保留未定答案的伏笔稿

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_foreshadowing",
    "description": "给作者一份可以单独审阅的伏笔稿，保留一条值得后续照应的线索、悬念、误导或读者期待。\n确需新增一条独立伏笔时使用。可以从已写的细节发展，也可以先提尚未写入的构想。只讨论可能性、续写眼前场景或判断是否回收时，直接处理。只记已发生的事，用剧情事实稿。\n一次围绕一个可以独立取舍的问题或期待。分清正文已经给出的线索、仍未确定的部分和建议怎样回应。新构想注明尚未写入。作者已定的答案、揭示条件和有意留白照原意保留。未定就保留疑问，不硬编谜底或期限。不要把已纠正的错误当成伏笔，也不要借这份稿改大纲或登记回收。\n核对本书已有资料和作者原话，依据够用就不重复查。声称正文已经写过，先读相关原章。作者已说定的取舍无需重复提案，除非另要独立稿。逐字登记走原文登记。修改未采用稿时先读准指定版本，保留作者手改。不要用新增代替修改或撤下正式条目。作者要求一起取舍时不拆开采用。\n当前只交稿，填 false，不传 after_answer。\n核对交付的是一条伏笔稿。交稿没有改变正文或进度。即使作者采用了这条设计，也不能据此认定正文已埋设或回收，不能把未定的猜想算成已确认的谜底。\ndelivered 表示已交稿，reused 表示沿用已有原件，no_change 表示没有新变更。交稿、发出确认题和正式采用分别看回执。已交稿但未能发问时不要重交。not_done 按原因补查或改正，unknown 先核实原记录，不直接重试。",
    "parameters": {
      "type": "object",
      "properties": {
        "title": {
          "type": "string",
          "minLength": 1,
          "description": "用短标题点明线索或期待，未定的答案不要写成定论。"
        },
        "content": {
          "type": "string",
          "minLength": 1,
          "description": "写清要照应什么。已有铺垫和拟写内容分开说，保留未定之处和已知的揭示条件。"
        },
        "tags": {
          "type": "array",
          "minItems": 1,
          "items": {
            "type": "string",
            "minLength": 1
          },
          "uniqueItems": true,
          "description": "只填便于找回这条线索的词。不要用标签把猜想写成定论。"
        },
        "used_materials": {
          "type": "array",
          "uniqueItems": true,
          "items": {
            "type": "string",
            "enum": [
              "M5"
            ]
          },
          "description": "只列真正用于本稿的有效材料短引用，包括实际采用的揭示限制和留白决定，底稿另列。没有另用材料填 []。 本次可选材料（数据）{\"M5\":\"青衣女人归还旧秤砣的原段\"}"
        },
        "proposal_note": {
          "type": "string",
          "minLength": 1,
          "description": "简述创作考虑、备选写法或改动影响。说明不随条目入档。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。多稿比较先交齐，已有明确决定不重复问。"
        }
      },
      "required": [
        "content",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "title": "旧秤砣的原主",
  "content": "青衣女人留下旧秤砣，说是物归原主。她指的是谁还没有坐实。后文可以从砣底刻痕追查，暂不认定刻痕同源。",
  "used_materials": [
    "M5"
  ],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_foreshadowing",
      "summary": "伏笔稿已交付，尚未写入正式作品。",
      "status": "delivered",
      "artifact_ref": "D35",
      "title": "伏笔稿",
      "production_write_performed": false
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": null,
  "observation_ref": "O45",
  "budget_after": null
}
```

</details>

<a id="tool-36"></a>

### T36　时间整理 整理一条时间关系

[时间整理 整理一条时间关系](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4551) · [原有场景](./2026-12-27-story-time-materials.md#L907)

本例条件　完整工具声明示例

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "record_time_relation",
    "description": "留下一条有出处的时间关系，方便以后续写、换线或回改时找回当时的依据。只保存你的理解，不改正文、设定或作者决定。\n本次允许留存，且作者要求整理或这层联系会影响后文时使用。已有资料足够，或只需讨论、试写、查证、核算时不用。纠正旧记录时不另记一条。\n先认准是哪一次，再选已读原段。通常用一句话，保留谁说的、条件和未定之处。确需推算且依据明确时，才改用一种结构表达。不要重复写解释、反向关系或推算结果。\n先看回执说明，确认是否留下、适用于哪里、能推到哪一步。约定不等于履行。已有就不重提，结果不明先回查。继续按作者当前的方向创作。",
    "parameters": {
      "type": "object",
      "additionalProperties": false,
      "required": [
        "evidence_refs",
        "relation"
      ],
      "properties": {
        "evidence_refs": {
          "type": "array",
          "items": {
            "type": "string",
            "minLength": 1
          },
          "minItems": 1,
          "uniqueItems": true,
          "description": "选本次可用原段旁的 time_ref。同段只选一次，可以跨页、跨章，排列不表示先后。本次可选出处（数据）[{\"source\":\"第四章《落笔》\",\"scope\":\"本书\",\"range\":\"t16\"},{\"source\":\"第六章《渡口》\",\"scope\":\"本书\",\"range\":\"t5\"}]"
        },
        "relation": {
          "description": "一次只记一条。通常写一句话。需要推算时，填 anchor、target，再从 order、day、elapsed 中选一项。已有对应时点就用只含 ref 的对象选取。本次可选时点（数据）[{\"ref\":\"P1\",\"label\":\"沈砚写下交给掌柜的便条那天\",\"source\":\"第四章《落笔》\"}]",
          "anyOf": [
            {
              "type": "string",
              "minLength": 1
            },
            {
              "type": "object",
              "additionalProperties": false,
              "required": [
                "anchor",
                "target"
              ],
              "properties": {
                "anchor": {
                  "anyOf": [
                    {
                      "type": "string",
                      "minLength": 1,
                      "description": "写能在所选原文中辨明的一次事件。"
                    },
                    {
                      "type": "object",
                      "additionalProperties": false,
                      "required": [
                        "ref"
                      ],
                      "properties": {
                        "ref": {
                          "type": "string",
                          "enum": [
                            "P1"
                          ],
                          "description": "只选本次给出的时点引用，不填原段号。"
                        }
                      }
                    }
                  ],
                  "description": "从哪一次算。写明参照事件，算时长时填起点。"
                },
                "target": {
                  "anyOf": [
                    {
                      "type": "string",
                      "minLength": 1,
                      "description": "写能在所选原文中辨明的一次事件。"
                    },
                    {
                      "type": "object",
                      "additionalProperties": false,
                      "required": [
                        "ref"
                      ],
                      "properties": {
                        "ref": {
                          "type": "string",
                          "enum": [
                            "P1"
                          ],
                          "description": "只选本次给出的时点引用，不填原段号。"
                        }
                      }
                    }
                  ],
                  "description": "要定位哪一次。写明目标事件，算时长时填终点。分清提议、约定和实际发生。"
                },
                "order": {
                  "type": "string",
                  "enum": [
                    "before",
                    "after",
                    "same_time",
                    "not_before",
                    "not_after"
                  ],
                  "description": "目标相对参照。before 早于，after 晚于，same_time 同一时刻，not_before 不早于，not_after 不晚于。后两种允许相等。"
                },
                "day": {
                  "description": "目标落在哪一天。同日用 same_day，其他只填下列一项。同日不表示同时。",
                  "anyOf": [
                    {
                      "type": "string",
                      "enum": [
                        "same_day"
                      ]
                    },
                    {
                      "type": "object",
                      "additionalProperties": false,
                      "properties": {
                        "after": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "目标比参照晚几日。次日填 1，后日填 2。"
                        },
                        "before": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "目标比参照早几日。昨日填 1，前日填 2。"
                        },
                        "nth": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "只在起算当天算第一日时用。第五日填 5，不减一。起算不明时用文字。"
                        }
                      },
                      "oneOf": [
                        {
                          "required": [
                            "after"
                          ]
                        },
                        {
                          "required": [
                            "before"
                          ]
                        },
                        {
                          "required": [
                            "nth"
                          ]
                        }
                      ]
                    }
                  ]
                },
                "elapsed": {
                  "type": "object",
                  "additionalProperties": false,
                  "properties": {
                    "days": {
                      "description": "按整日填，不用来表示跨了几个日期。确数直接填数字。只有明确界限才填 min、max 或两者。",
                      "anyOf": [
                        {
                          "type": "integer",
                          "minimum": 1
                        },
                        {
                          "type": "object",
                          "additionalProperties": false,
                          "properties": {
                            "min": {
                              "type": "integer",
                              "minimum": 1,
                              "description": "至少多少，含这个数。只知上限就省略。"
                            },
                            "max": {
                              "type": "integer",
                              "minimum": 1,
                              "description": "至多多少，含这个数。只知下限就省略。"
                            }
                          },
                          "minProperties": 1
                        }
                      ]
                    },
                    "weeks": {
                      "description": "按整周填，不自行折成天数。确数直接填数字。只有明确界限才填 min、max 或两者。",
                      "anyOf": [
                        {
                          "type": "integer",
                          "minimum": 1
                        },
                        {
                          "type": "object",
                          "additionalProperties": false,
                          "properties": {
                            "min": {
                              "type": "integer",
                              "minimum": 1,
                              "description": "至少多少，含这个数。只知上限就省略。"
                            },
                            "max": {
                              "type": "integer",
                              "minimum": 1,
                              "description": "至多多少，含这个数。只知下限就省略。"
                            }
                          },
                          "minProperties": 1
                        }
                      ]
                    }
                  },
                  "oneOf": [
                    {
                      "required": [
                        "days"
                      ]
                    },
                    {
                      "required": [
                        "weeks"
                      ]
                    }
                  ],
                  "description": "从起点到终点实际经过或明确限定的时长。按原单位只填一项。估计、未满、超过等无法准确表达的说法用文字。"
                }
              },
              "oneOf": [
                {
                  "required": [
                    "order"
                  ]
                },
                {
                  "required": [
                    "day"
                  ]
                },
                {
                  "required": [
                    "elapsed"
                  ]
                }
              ]
            }
          ]
        }
      }
    }
  }
}
```

**调用参数示例**

```json
{
  "evidence_refs": [
    "S4",
    "S7"
  ],
  "relation": {
    "anchor": {
      "ref": "P1"
    },
    "target": "便条中提议的见面日",
    "day": {
      "after": 2
    }
  }
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "source_refs": [],
    "versions": {
      "observation:demo_time_1": "demo_relation_version"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null,
    "content": {
      "tool": "record_time_relation",
      "summary": "已整理，适用于本书。未改动正文、正式资料或作者决定。按这条解释和已核前提，便条提议的见面日在落笔日后两日，即三月初九。是否赴约仍需另查。",
      "sources": [
        {
          "source": "第四章《落笔》",
          "range": "t16"
        },
        {
          "source": "第六章《渡口》",
          "range": "t5"
        }
      ]
    }
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "observation:demo_time_1",
  "budget_after": null
}
```

</details>

<a id="tool-37"></a>

### T37　时间更正 更正一条 AI 时间解释

[时间更正 更正一条 AI 时间解释](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4711) · [原有场景](./2026-12-27-story-time-materials.md#L1280)

本例条件　AI 有据更正，允许沿用原据或重新选择

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_ai_time_relation",
    "description": "用有依据的新解释一次改正同一件事的 AI 时间记录，供后续续写、换线或回改使用。\n已核对原文，既能指出原解释错在哪里，也能说清现在可以确定什么时使用。只错在回答或稿件里就改对应内容。不能改作者已裁定的部分。\n选准原记录，直接给出更正后的完整关系。保留仍成立的内容和限制。原文只说大概，就保留估计。不要先撤再补。\n按回执使用更正后的解释。没有生效时不改用撤下或新增。正文和其他约定不随之改变。\n只用本书本次可选的已读记录。结果不明先回查，不重复提交。按作者当前方向继续。",
    "parameters": {
      "type": "object",
      "additionalProperties": false,
      "required": [
        "target_ref",
        "relation"
      ],
      "properties": {
        "target_ref": {
          "type": "string",
          "enum": [
            "R3"
          ],
          "description": "选要更正的那条 AI 时间解释。用记录的 ref，不填原段或时点引用。本次可选记录（数据）[{\"ref\":\"R3\",\"label\":\"便条中提议的见面日被记成读条后两日\",\"source\":\"第四章《落笔》、第六章《渡口》\",\"scope\":\"本书\",\"state\":\"AI 整理，当前有效\"}]"
        },
        "relation": {
          "description": "给出同一事项更正后的完整关系。通常写一句话。需要推算时，填 anchor、target，再从 order、day、elapsed 中选一项。已有对应时点就用只含 ref 的对象选取。本次可选时点（数据）[{\"ref\":\"P1\",\"label\":\"沈砚写下交给掌柜的便条那天\",\"source\":\"第四章《落笔》\"}]",
          "anyOf": [
            {
              "type": "string",
              "minLength": 1
            },
            {
              "type": "object",
              "additionalProperties": false,
              "required": [
                "anchor",
                "target"
              ],
              "properties": {
                "anchor": {
                  "anyOf": [
                    {
                      "type": "string",
                      "minLength": 1,
                      "description": "写能在所选原文中辨明的一次事件。"
                    },
                    {
                      "type": "object",
                      "additionalProperties": false,
                      "required": [
                        "ref"
                      ],
                      "properties": {
                        "ref": {
                          "type": "string",
                          "enum": [
                            "P1"
                          ],
                          "description": "只选本次给出的时点引用，不填原段号。"
                        }
                      }
                    }
                  ],
                  "description": "从哪一次算。写明参照事件，算时长时填起点。"
                },
                "target": {
                  "anyOf": [
                    {
                      "type": "string",
                      "minLength": 1,
                      "description": "写能在所选原文中辨明的一次事件。"
                    },
                    {
                      "type": "object",
                      "additionalProperties": false,
                      "required": [
                        "ref"
                      ],
                      "properties": {
                        "ref": {
                          "type": "string",
                          "enum": [
                            "P1"
                          ],
                          "description": "只选本次给出的时点引用，不填原段号。"
                        }
                      }
                    }
                  ],
                  "description": "要定位哪一次。写明目标事件，算时长时填终点。分清提议、约定和实际发生。"
                },
                "order": {
                  "type": "string",
                  "enum": [
                    "before",
                    "after",
                    "same_time",
                    "not_before",
                    "not_after"
                  ],
                  "description": "目标相对参照。before 早于，after 晚于，same_time 同一时刻，not_before 不早于，not_after 不晚于。后两种允许相等。"
                },
                "day": {
                  "description": "目标落在哪一天。同日用 same_day，其他只填下列一项。同日不表示同时。",
                  "anyOf": [
                    {
                      "type": "string",
                      "enum": [
                        "same_day"
                      ]
                    },
                    {
                      "type": "object",
                      "additionalProperties": false,
                      "properties": {
                        "after": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "目标比参照晚几日。次日填 1，后日填 2。"
                        },
                        "before": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "目标比参照早几日。昨日填 1，前日填 2。"
                        },
                        "nth": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "只在起算当天算第一日时用。第五日填 5，不减一。起算不明时用文字。"
                        }
                      },
                      "oneOf": [
                        {
                          "required": [
                            "after"
                          ]
                        },
                        {
                          "required": [
                            "before"
                          ]
                        },
                        {
                          "required": [
                            "nth"
                          ]
                        }
                      ]
                    }
                  ]
                },
                "elapsed": {
                  "type": "object",
                  "additionalProperties": false,
                  "properties": {
                    "days": {
                      "description": "按整日填，不用来表示跨了几个日期。确数直接填数字。只有明确界限才填 min、max 或两者。",
                      "anyOf": [
                        {
                          "type": "integer",
                          "minimum": 1
                        },
                        {
                          "type": "object",
                          "additionalProperties": false,
                          "properties": {
                            "min": {
                              "type": "integer",
                              "minimum": 1,
                              "description": "至少多少，含这个数。只知上限就省略。"
                            },
                            "max": {
                              "type": "integer",
                              "minimum": 1,
                              "description": "至多多少，含这个数。只知下限就省略。"
                            }
                          },
                          "minProperties": 1
                        }
                      ]
                    },
                    "weeks": {
                      "description": "按整周填，不自行折成天数。确数直接填数字。只有明确界限才填 min、max 或两者。",
                      "anyOf": [
                        {
                          "type": "integer",
                          "minimum": 1
                        },
                        {
                          "type": "object",
                          "additionalProperties": false,
                          "properties": {
                            "min": {
                              "type": "integer",
                              "minimum": 1,
                              "description": "至少多少，含这个数。只知上限就省略。"
                            },
                            "max": {
                              "type": "integer",
                              "minimum": 1,
                              "description": "至多多少，含这个数。只知下限就省略。"
                            }
                          },
                          "minProperties": 1
                        }
                      ]
                    }
                  },
                  "oneOf": [
                    {
                      "required": [
                        "days"
                      ]
                    },
                    {
                      "required": [
                        "weeks"
                      ]
                    }
                  ],
                  "description": "从起点到终点实际经过或明确限定的时长。按原单位只填一项。估计、未满、超过等无法准确表达的说法用文字。"
                }
              },
              "oneOf": [
                {
                  "required": [
                    "order"
                  ]
                },
                {
                  "required": [
                    "day"
                  ]
                },
                {
                  "required": [
                    "elapsed"
                  ]
                }
              ]
            }
          ]
        },
        "evidence_refs": {
          "type": "array",
          "items": {
            "type": "string",
            "minLength": 1
          },
          "minItems": 1,
          "uniqueItems": true,
          "description": "沿用已核实的原依据时省略。要改出处时，选更正后所需的全部 time_ref，包括仍保留的原段。本次可选出处（数据）[{\"source\":\"第四章《落笔》\",\"scope\":\"本书\",\"range\":\"t16\"},{\"source\":\"第六章《渡口》\",\"scope\":\"本书\",\"range\":\"t5\"}]"
        }
      }
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "R3",
  "relation": {
    "anchor": {
      "ref": "P1"
    },
    "target": "便条中提议的见面日",
    "day": {
      "after": 2
    }
  }
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "source_refs": [],
    "versions": {
      "observation:example_1": "relation_version_example_1"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null,
    "content": {
      "tool": "revise_ai_time_relation",
      "summary": "已更正这张便条的起算日。现在按从落笔日算后日理解，旧解释已退出。正文未改。按当前有效依据，提议的见面日为三月初九。对方是否赴约仍未确定，不能据此断定已经发生。"
    }
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "observation:example_1",
  "budget_after": null
}
```

</details>

<a id="tool-38"></a>

### T38　时间撤下 撤下一条 AI 错误关联

[时间撤下 撤下一条 AI 错误关联](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4753) · [原有场景](./2026-12-27-story-time-materials.md#L1434)

本例条件　AI 仅撤下，已有依据足够

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "retract_ai_time_relation",
    "description": "停止使用一条已经查明有误的 AI 时间关联，保留原文、两端事件和其他独立依据。\n原文足以排除这层联系，又没有可保留的同一关系时使用。只是没查到、仍有疑问或人物后来改期，都不足以撤下。作者裁定的内容不能自行撤下。\n选准误连的那一条，简要说明哪处原文能排除它。不填替代答案。同一事项有据可改时，直接更正。\n回执确认撤下后，只排除这条关联，不证明反面成立。后续不再依靠它推算，其他独立依据仍可查用。\n本次依据已核实，无需补选原段。\n只用本书本次可选的已读记录。结果不明先回查，不重复提交。按作者当前方向继续。",
    "parameters": {
      "type": "object",
      "additionalProperties": false,
      "required": [
        "target_ref",
        "reason"
      ],
      "properties": {
        "target_ref": {
          "type": "string",
          "enum": [
            "R8"
          ],
          "description": "选要撤下的那条 AI 错误关联。用记录的 ref，不填原段或时点引用。本次可选记录（数据）[{\"ref\":\"R8\",\"label\":\"把第八户的第五日交接期限关联到孙婆这次托付\",\"source\":\"第 31 章、第 79 章\",\"scope\":\"本书\",\"state\":\"AI 整理，当前有效\"}]"
        },
        "reason": {
          "type": "string",
          "minLength": 1,
          "description": "用一句话说明原文哪里表明这层联系不成立。不要猜另一种答案。"
        }
      }
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "R8",
  "reason": "第五日是和第八户的约定。托孙婆这次只说了预计时间，不能共用那个期限。"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "source_refs": [],
    "versions": {
      "observation:example_2": "relation_version_example_2"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null,
    "content": {
      "tool": "retract_ai_time_relation",
      "summary": "已撤下把第五日晌午套在孙婆这次托付上的关联。保留原文及独立依据，没有指定替代关系。回第八户接孩子的原约定另有依据，继续有效。"
    }
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "observation:example_2",
  "budget_after": null
}
```

</details>

<a id="tool-39"></a>

### T39　时间纠正 落实作者对一条时间解释的纠正

[时间纠正 落实作者对一条时间解释的纠正](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L4789) · [原有场景](./2026-12-27-story-time-materials.md#L1491)

本例条件　作者改正，选择本次发言和效果

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "apply_author_time_correction",
    "description": "按作者本次明确的原话处理一条已有时间解释，保留原文和作者纠正的区别。\n作者已经说清要怎样处理这一处时使用。疑问、人物台词、旧问句、只改这稿或试另一种写法都不能当作授权。改变后续安排或改正文，沿相应入口办理。\n选准作者所指的记录，保留原话里的否定、条件和范围。只办作者说定的那一项。所指或效果不清时先核对，不替作者补答案。\n按回执说明哪一处现在如何理解、哪些仍未确定。未改正文，不重复登记成全书取舍。\n只用本书本次可选的已读记录。结果不明先回查，不重复提交。按作者当前方向继续。",
    "parameters": {
      "type": "object",
      "additionalProperties": false,
      "required": [
        "target_ref",
        "operation",
        "author_content_source_ref",
        "statement"
      ],
      "properties": {
        "target_ref": {
          "type": "string",
          "enum": [
            "R3"
          ],
          "description": "选作者这次明确纠正的那条记录。用记录的 ref，不填原段或时点引用。本次可选记录（数据）[{\"ref\":\"R3\",\"label\":\"便条中提议的见面日被记成读条后两日\",\"source\":\"第四章《落笔》、第六章《渡口》\",\"scope\":\"本书\",\"state\":\"AI 整理，当前有效\"}]"
        },
        "operation": {
          "type": "string",
          "enum": [
            "retract",
            "replace"
          ],
          "description": "retract 只落实作者的否定，不指定替代。replace 按作者明确给出的新解释改正这一处。"
        },
        "author_content_source_ref": {
          "type": "string",
          "enum": [
            "A1",
            "A2"
          ],
          "description": "选作者在本次委托中亲自作出这项纠正的发言。本次可选发言（数据）[{\"ref\":\"A1\",\"label\":\"本次作者委托\"},{\"ref\":\"A2\",\"label\":\"本次作者补充\"}]"
        },
        "statement": {
          "type": "object",
          "additionalProperties": false,
          "required": [
            "quote"
          ],
          "properties": {
            "quote": {
              "type": "string",
              "minLength": 1,
              "description": "原样摘取，保留所指、否定、条件和范围。不要用问句或自己的概括代替。"
            },
            "occurrence": {
              "type": "integer",
              "minimum": 1,
              "description": "同一句在该发言中重复时，填第几次出现。从 1 开始，重叠也计入。"
            }
          },
          "description": "选出能独立说明这次纠正的连续作者原话。"
        },
        "relation": {
          "type": "object",
          "additionalProperties": false,
          "required": [
            "anchor",
            "target"
          ],
          "properties": {
            "anchor": {
              "anyOf": [
                {
                  "type": "string",
                  "minLength": 1,
                  "description": "写能在所选原文中辨明的一次事件。"
                },
                {
                  "type": "object",
                  "additionalProperties": false,
                  "required": [
                    "ref"
                  ],
                  "properties": {
                    "ref": {
                      "type": "string",
                      "enum": [
                        "P1"
                      ],
                      "description": "只选本次给出的时点引用，不填原段号。"
                    }
                  }
                }
              ],
              "description": "从哪一次算。写明参照事件，算时长时填起点。"
            },
            "target": {
              "anyOf": [
                {
                  "type": "string",
                  "minLength": 1,
                  "description": "写能在所选原文中辨明的一次事件。"
                },
                {
                  "type": "object",
                  "additionalProperties": false,
                  "required": [
                    "ref"
                  ],
                  "properties": {
                    "ref": {
                      "type": "string",
                      "enum": [
                        "P1"
                      ],
                      "description": "只选本次给出的时点引用，不填原段号。"
                    }
                  }
                }
              ],
              "description": "要定位哪一次。写明目标事件，算时长时填终点。分清提议、约定和实际发生。"
            },
            "order": {
              "type": "string",
              "enum": [
                "before",
                "after",
                "same_time",
                "not_before",
                "not_after"
              ],
              "description": "目标相对参照。before 早于，after 晚于，same_time 同一时刻，not_before 不早于，not_after 不晚于。后两种允许相等。"
            },
            "day": {
              "description": "目标落在哪一天。同日用 same_day，其他只填下列一项。同日不表示同时。",
              "anyOf": [
                {
                  "type": "string",
                  "enum": [
                    "same_day"
                  ]
                },
                {
                  "type": "object",
                  "additionalProperties": false,
                  "properties": {
                    "after": {
                      "type": "integer",
                      "minimum": 1,
                      "description": "目标比参照晚几日。次日填 1，后日填 2。"
                    },
                    "before": {
                      "type": "integer",
                      "minimum": 1,
                      "description": "目标比参照早几日。昨日填 1，前日填 2。"
                    },
                    "nth": {
                      "type": "integer",
                      "minimum": 1,
                      "description": "只在起算当天算第一日时用。第五日填 5，不减一。起算不明时用文字。"
                    }
                  },
                  "oneOf": [
                    {
                      "required": [
                        "after"
                      ]
                    },
                    {
                      "required": [
                        "before"
                      ]
                    },
                    {
                      "required": [
                        "nth"
                      ]
                    }
                  ]
                }
              ]
            },
            "elapsed": {
              "type": "object",
              "additionalProperties": false,
              "properties": {
                "days": {
                  "description": "按整日填，不用来表示跨了几个日期。确数直接填数字。只有明确界限才填 min、max 或两者。",
                  "anyOf": [
                    {
                      "type": "integer",
                      "minimum": 1
                    },
                    {
                      "type": "object",
                      "additionalProperties": false,
                      "properties": {
                        "min": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "至少多少，含这个数。只知上限就省略。"
                        },
                        "max": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "至多多少，含这个数。只知下限就省略。"
                        }
                      },
                      "minProperties": 1
                    }
                  ]
                },
                "weeks": {
                  "description": "按整周填，不自行折成天数。确数直接填数字。只有明确界限才填 min、max 或两者。",
                  "anyOf": [
                    {
                      "type": "integer",
                      "minimum": 1
                    },
                    {
                      "type": "object",
                      "additionalProperties": false,
                      "properties": {
                        "min": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "至少多少，含这个数。只知上限就省略。"
                        },
                        "max": {
                          "type": "integer",
                          "minimum": 1,
                          "description": "至多多少，含这个数。只知下限就省略。"
                        }
                      },
                      "minProperties": 1
                    }
                  ]
                }
              },
              "oneOf": [
                {
                  "required": [
                    "days"
                  ]
                },
                {
                  "required": [
                    "weeks"
                  ]
                }
              ],
              "description": "从起点到终点实际经过或明确限定的时长。按原单位只填一项。估计、未满、超过等无法准确表达的说法用文字。"
            }
          },
          "oneOf": [
            {
              "required": [
                "order"
              ]
            },
            {
              "required": [
                "day"
              ]
            },
            {
              "required": [
                "elapsed"
              ]
            }
          ],
          "description": "只在 replace 时使用。作者原话已足够就省略。确需推算且原话说清两端和关系时才填结构，不重述原话。填 anchor、target，再从 order、day、elapsed 中选一项。已有对应时点就用只含 ref 的对象选取。本次可选时点（数据）[{\"ref\":\"P1\",\"label\":\"沈砚写下交给掌柜的便条那天\",\"source\":\"第四章《落笔》\"}]"
        }
      },
      "oneOf": [
        {
          "properties": {
            "operation": {
              "enum": [
                "retract"
              ]
            }
          },
          "not": {
            "required": [
              "relation"
            ]
          }
        },
        {
          "properties": {
            "operation": {
              "enum": [
                "replace"
              ]
            }
          }
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "R3",
  "operation": "replace",
  "author_content_source_ref": "A2",
  "statement": {
    "quote": "这张便条的“后日”从写条那天算，不从读到那天算。"
  },
  "relation": {
    "anchor": {
      "ref": "P1"
    },
    "target": "便条中提议的见面日",
    "day": {
      "after": 2
    }
  }
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "source_refs": [],
    "versions": {
      "observation:example_3": "relation_version_example_3"
    },
    "coverage": {},
    "omissions": [],
    "next_offset": null,
    "content": {
      "tool": "apply_author_time_correction",
      "summary": "已按作者原话将这张便条的起算依据改正为从写条日算后日，仅适用于这张便条。正文未改。按当前有效依据，提议的见面日为三月初九。"
    }
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "observation:example_3",
  "budget_after": null
}
```

</details>

<a id="tool-40"></a>

### T40　17 独立起稿

[17 独立起稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5002) · [原有场景](./2026-12-28-prose-and-structure-tools.md#L149)

本例条件　普通顺写，主创随稿选择第六章并拟名

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "write_new_prose",
    "description": "为本书独立写一份新正文。可以写新章，也可以给已有空章或空场第一次写正文。\n开篇、顺写新章、跳写、插章、填空，或作者明确要另写一版时用。续接、修改或重写指定稿时沿原稿处理，未入书的稿也有原件。修订受阻不要改用新建。只讨论就直接回答。\n先对照作者委托和本次位置。取材不改变写作位置。接住前文留下的后果，结合人物此刻的处境和作者最新方向写好这一场。缺关键依据再查，无须先列大纲、做章设计或建目录。\n从本次可写位置中选一处。即使只有一处，也要核对作者要写的是否就是这里。\n要换位置或所需位置未列出，先用 read_structure 核位，等结果返回后再写。\n要给作者看就直接交稿。只有自己还要推敲时才内部试写。\n核对回执中的位置、稿件和交付结果。内部试写还没交稿。交稿和发出确认题都还没入书。作者只要看稿时，交出原件即可，不在对话里重抄。结果不明先回查原记录，不重复提交。",
    "parameters": {
      "type": "object",
      "properties": {
        "target": {
          "type": "integer",
          "enum": [
            6
          ],
          "description": "只填本次列出的一个值。不要另填位置类型、前后章或内部编号。可写位置（数据）[{\"value\":6,\"label\":\"第一卷《渡口》· 第五章《夜航》之后新建全书第六章，需拟章名\"}]"
        },
        "chapter_title": {
          "type": "string",
          "minLength": 1,
          "description": "填写这份新稿拟用的章名。作者指定时照用，未指定时可根据成稿拟名。工作设计中的暂名可调整。"
        },
        "body": {
          "type": "string",
          "minLength": 1,
          "description": "写出这一份新稿的全部正文，保留所需换行。不要夹带工具说明、取材清单或稿外解释。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string",
            "enum": [
              "M1",
              "M2"
            ]
          },
          "uniqueItems": true,
          "description": "只选实际用到的本次材料短引用，包括影响写法的取舍和留白。没有用到才填 []。只读过、只用来定位的不要选。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"第五章末 · 她答应在最后一班船前带弟弟回家\"},{\"ref\":\"M2\",\"label\":\"作者的取舍 · 本章先不揭开船夫的身份\"}]"
        },
        "purpose": {
          "type": "string",
          "enum": [
            "deliver",
            "draft"
          ],
          "description": "deliver 把稿件交给作者。draft 只在内部试写，不传确认或答后字段。作者说“先写一版给我看”用 deliver。"
        },
        "request_confirmation": {
          "type": "boolean",
          "description": "false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"
        },
        "after_answer": {
          "type": "string",
          "enum": [
            "continue",
            "finish"
          ],
          "description": "答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"
        }
      },
      "required": [
        "target",
        "chapter_title",
        "body",
        "used_materials",
        "purpose"
      ],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {
            "purpose": {
              "enum": [
                "draft"
              ]
            }
          },
          "not": {
            "anyOf": [
              {
                "required": [
                  "request_confirmation"
                ]
              },
              {
                "required": [
                  "after_answer"
                ]
              }
            ]
          }
        },
        {
          "properties": {
            "purpose": {
              "enum": [
                "deliver"
              ]
            },
            "request_confirmation": {
              "enum": [
                false
              ]
            }
          },
          "required": [
            "request_confirmation"
          ],
          "not": {
            "required": [
              "after_answer"
            ]
          }
        },
        {
          "properties": {
            "purpose": {
              "enum": [
                "deliver"
              ]
            },
            "request_confirmation": {
              "enum": [
                true
              ]
            }
          },
          "required": [
            "request_confirmation",
            "after_answer"
          ]
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "target": 6,
  "chapter_title": "最后一班船",
  "body": "她把两张船票都塞进弟弟手里。\n“姐，你呢？”\n她替他拢好衣领，往跳板下退了一步。",
  "used_materials": [
    "M1",
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D1",
      "position": "第一卷《渡口》拟建第六章《最后一班船》",
      "production_write_performed": false,
      "summary": "第一卷《渡口》拟建第六章《最后一班船》已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-41"></a>

### T41　18A 末尾续写

[18A 末尾续写](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5180) · [原有场景](./2026-12-28-prose-and-structure-tools.md#L908)

本例条件　多个底稿，接手改版并同时改拟建章名

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "append_prose",
    "description": "在指定版本的正文末尾接着写，只增加新文字，原文保持不变。\n作者要把这一章或这一稿接下去时用。写下一章或给空章起稿用独立起稿。要插在中间、改原句再续或只改题名，用局部修订。只讨论就直接回答。\n先认准作者要接的版本，读到它的真实结尾。接住最后的动作、视角和语气，结合人物此刻所知和作者最新方向往下写。缺关键依据再查。只交新增正文，不抄原结尾，不改投别稿。\n只选作者要接的那一版。章号相同也可能是不同稿，不能默认选最新稿。\n要接的版本不在这里，先核原件。不要为了交稿改选别的版本。\n续未入书稿时，沿所选原稿或作者已提交的手改版形成新版本，不另建一章。\n只有选中的稿件本身拟建新章，且本次还要改章名时，才一起给新章名。\n对照回执核实接的是哪一版、交出了什么。内部试写还没交稿，交稿或发出确认题都还没入书。只要看稿时不在对话里重抄。结果不明先回查，不重复续写。",
    "parameters": {
      "type": "object",
      "properties": {
        "target_ref": {
          "type": "string",
          "enum": [
            "D2",
            "H2"
          ],
          "description": "从本次可续写的底稿中原样选一个引用。核对章、版本、末句和交付范围。可选底稿（数据）[{\"ref\":\"D2\",\"label\":\"拟建第六章《归舟》第二稿原件\",\"end\":\"弟弟把票退了回来。\"},{\"ref\":\"H2\",\"label\":\"拟建第六章《归舟》第二稿 · 作者已提交手改版\",\"end\":\"弟弟收了票，把她的手指一根根掰开。\"}]"
        },
        "body": {
          "type": "string",
          "minLength": 1,
          "description": "只写紧接原文之后的新增正文，保留新增内容内部的换行。不要重写旧句、抄标题、加分隔空行或写稿外说明。"
        },
        "join": {
          "type": "string",
          "enum": [
            "paragraph",
            "inline"
          ],
          "description": "通常省略，paragraph 另起一段。要紧接原句或同段继续才选 inline。不能删改原有换行。"
        },
        "chapter_title": {
          "type": "string",
          "minLength": 1,
          "description": "仅在续写这份拟建新章稿时一并改题。沿用原名就省略。不能用标题换章。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string",
            "enum": [
              "M2"
            ]
          },
          "uniqueItems": true,
          "description": "只选这次续写实际用到的材料，包括影响写法的取舍和留白。只用来定位的不选。无需重列原稿继承的依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M2\",\"label\":\"本次仍不揭晓船夫身份\"}]"
        },
        "purpose": {
          "type": "string",
          "enum": [
            "deliver"
          ],
          "description": "本次只可交给作者，填 deliver。"
        },
        "request_confirmation": {
          "type": "boolean",
          "description": "false 只交稿供阅读或继续修改。确需作者当场决定是否入书时填 true，并给出 after_answer。不要重复发题。"
        },
        "after_answer": {
          "type": "string",
          "enum": [
            "continue",
            "finish"
          ],
          "description": "答后还要核对、回应或继续写，选 continue。只有作者点选后本次委托就全部完成，才选 finish。自由答复仍由你理解。"
        }
      },
      "required": [
        "target_ref",
        "body",
        "used_materials",
        "purpose",
        "request_confirmation"
      ],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {
            "purpose": {
              "enum": [
                "deliver"
              ]
            },
            "request_confirmation": {
              "enum": [
                false
              ]
            }
          },
          "required": [
            "request_confirmation"
          ],
          "not": {
            "required": [
              "after_answer"
            ]
          }
        },
        {
          "properties": {
            "purpose": {
              "enum": [
                "deliver"
              ]
            },
            "request_confirmation": {
              "enum": [
                true
              ]
            }
          },
          "required": [
            "request_confirmation",
            "after_answer"
          ]
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "target_ref": "H2",
  "body": "她的掌心还拢着，直到渡船转过了芦苇荡。",
  "chapter_title": "回潮",
  "used_materials": [
    "M2"
  ],
  "purpose": "deliver",
  "request_confirmation": true,
  "after_answer": "continue"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D12",
      "position": "拟建第六章《回潮》",
      "scope": "拟建新章的完整派生稿",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D2",
        "source": "作者已提交手改版"
      },
      "join": "paragraph",
      "confirmation": "registered",
      "question_ref": "Q12",
      "wait": "awaiting_author",
      "after_answer": "continue",
      "summary": "沿第六章第二稿的作者已提交手改版接写，已保留这版原文。新版本仍写到第一卷第五章之后。本稿拟用章名已从《归舟》改为《回潮》。已交稿。确认题已登记，正在等作者回答。未入书，不要重复发题。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O12",
  "budget_after": null
}
```

</details>

<a id="tool-42"></a>

### T42　18B 局部修订

[18B 局部修订](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5349) · [原有场景](./2026-12-28-prose-and-structure-tools.md#L1314)

本例条件　圈选一句，只替换选区

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_prose",
    "description": "按作者要求替换本次圈定的文字。保留选区外的原文和手改。只读到的其他问题可在交稿后指出，不要替作者扩大范围。\n只改作者圈定的这一段。body 写整个选区改后的文字，不抄选区外原文，不另选底稿或位置。选区（数据）{\"label\":\"拟建第六章《归舟》第二稿 · 作者手改版\",\"selected_text\":\"昨儿是你接的她。\"}\n核对实际底稿、发生的变化和未改项。交稿或发题都还没入书。需要确认成稿原句时读回新版本。结果不明先查记录，不重复交稿。",
    "parameters": {
      "type": "object",
      "properties": {
        "body": {
          "type": "string",
          "description": "只写选区替换后的全部文字，保留所需换行。作者明确要删掉整个选区时，才填空字符串。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string",
            "enum": [
              "M1"
            ]
          },
          "uniqueItems": true,
          "description": "只选本次真正用到的材料，包括影响写法的取舍和留白。只用来定位的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者刚确认 · 上次接人的是说话者本人\"}]"
        },
        "purpose": {
          "type": "string",
          "enum": [
            "deliver"
          ],
          "description": "本次只可交给作者，填 deliver。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "本次交稿只能填 false，不传 after_answer。"
        }
      },
      "required": [
        "body",
        "used_materials",
        "purpose",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "body": "上回是我接的她。",
  "used_materials": [
    "M1"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D21",
      "production_write_performed": false,
      "revision_of": {
        "artifact_ref": "D2",
        "source": "已提交手改版"
      },
      "changes": [
        {
          "item": 1,
          "ref": "选区",
          "before": "昨儿是你接的她。",
          "after": "上回是我接的她。"
        }
      ],
      "summary": "仅替换第六章第二稿的作者手改版的选区，选区外原文不变。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O21",
  "budget_after": null
}
```

</details>

<a id="tool-43"></a>

### T43　18C 整体重写

[18C 整体重写](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5565) · [原有场景](./2026-12-28-prose-and-structure-tools.md#L2116)

本例条件　多个有正文的场，保留中间空场

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "rewrite_prose",
    "description": "沿指定版本，重写一整章或一整份已有正文，交出可与原稿对照的新版本。\n只有作者明确要整体重写，且已读完所指的同一版本时才用。通读后只改几处用局部修订，只接结尾用末尾续写，独立另起新稿用独立起稿。局部修改受阻不要扩大范围。只讨论就直接回答。\n核准底稿，分清作者要保留和要改变的内容。沿最新方向重组行动和因果，顾及人物此刻所知、前文的后果和后文的衔接。缺关键依据先查。交出所指范围内的完整新正文。\n已选且已读全这一版，不传 target_ref。重写范围（数据）{\"label\":\"第五章《夜航》 · 正式章全文，第二场为空\"}\n要改的版本未列出，先查指定原件并读全，不换用同章的其他版本。\n这次重写指定章的全部正式正文。原章在采用前保持不变。\n这一章有多个实际正文场。按下列场逐一交齐，每场写完整。保留原场、次序和空位，不把全文放在一个场里。\n核对实际底稿、改动范围和交付结果。内部试写还没交稿，交稿或发题都还没入书。要断言某句已保留或改好，先核对实际结果。结果不明先回查，不重复提交。",
    "parameters": {
      "type": "object",
      "properties": {
        "scene_replacements": {
          "type": "object",
          "properties": {
            "S1": {
              "type": "string",
              "minLength": 1,
              "description": "第一场的完整新正文。原场起于码头告别。"
            },
            "S3": {
              "type": "string",
              "minLength": 1,
              "description": "第三场的完整新正文。原场起于渡船离岸。"
            }
          },
          "required": [
            "S1",
            "S3"
          ],
          "additionalProperties": false,
          "description": "依次填写列出的全部正文场。每项只填该场完整新正文，保留场内换行。不要填空场、复制场名或添加场间分隔符。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string",
            "enum": [
              "M1"
            ]
          },
          "uniqueItems": true,
          "description": "只选这次重写真正用到的材料，包括影响写法的取舍和留白。只为定位读过的不选，不重报沿用的原稿依据。没有新增取材填 []。本次可选材料（数据）[{\"ref\":\"M1\",\"label\":\"作者取舍 · 姐姐留在岸上，弟弟不能知道她留下的原因\"}]"
        },
        "purpose": {
          "type": "string",
          "enum": [
            "deliver"
          ],
          "description": "本次只可交给作者，填 deliver。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "本次交稿只能填 false，不传 after_answer。"
        }
      },
      "required": [
        "scene_replacements",
        "used_materials",
        "purpose",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "scene_replacements": {
    "S1": "姐姐先把我的箱子扔上船。我只好跟着跳了上去。",
    "S3": "等我转过身，跳板已经抽走。她还站在岸上，朝我做了个拧紧箱扣的手势。"
  },
  "used_materials": [
    "M1"
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D33",
      "position": "第五章《夜航》",
      "scope": "按原场替换整章",
      "production_write_performed": false,
      "sections": [
        {
          "ref": "S1",
          "changed": true
        },
        {
          "ref": "S3",
          "changed": true
        }
      ],
      "empty_positions_preserved": true,
      "summary": "第五章《夜航》整章重写稿。已按原顺序交齐2个有正文的场，保留空场和空位。整章一次决定，原章目前未改。已交稿，作者可读。未发确认题，未入书。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O33",
  "budget_after": null
}
```

</details>

<a id="tool-44"></a>

### T44　18D 只调分段

[18D 只调分段](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5746) · [原有场景](./2026-12-28-prose-and-structure-tools.md#L2626)

本例条件　已选章节，三处变化，只给作者看

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "format_prose",
    "description": "只调整本书一章正式正文的分段和段间留白。你选换行位置，应用按原文生成只读预览，字句、标点和空格都保留。\n作者要拆段、并段或增减空行时用。只问读感就直接讨论。要改字句时另按修改范围处理。不要用重写全文代替分段。\n先读全指定章的同一版正文，认准作者允许调整的范围。结合说话人、动作、视角和揭示时机判断哪里该停、哪里应连读。只报确实要改的位置和改后的换行数。不要提交正文。\n已选定这一章和版本，直接沿用，不传 target_ref（数据）{\"label\":\"第三章《门外》 · 当前正式版\"}\n从本次 read_chapter 返回的 formatting_boundaries 中选。遇到重复句，核对所在场和左右原文，不按相同字句批量处理。\n没有所需位置时先核本章的分段读页。确实不可调就说明限制，不猜编号，不挪到相邻句。\n其余位置按原样保留，不要逐处填写“保持不变”。\n按回执核对实际改动和未变处。预览已交付时，正式正文仍未改变。没有需要调整的地方就说明理由，不为交方案硬改。结果不明先回查，不重复提交。",
    "parameters": {
      "type": "object",
      "properties": {
        "line_break_changes": {
          "type": "array",
          "minItems": 1,
          "uniqueItems": true,
          "description": "只列要调整的位置，每处一次。同一章的多处变化合在一起交。没有变化就不调用。",
          "items": {
            "type": "object",
            "properties": {
              "boundary_id": {
                "type": "string",
                "enum": [
                  "f1",
                  "f2",
                  "f3",
                  "f4"
                ],
                "description": "原样选一个本次给出的换行位置引用。看清前后文字，不传句子、段号、字节位置或原文片段编号。"
              },
              "lines": {
                "type": "integer",
                "enum": [
                  0,
                  1,
                  2
                ],
                "description": "填改后这里一共有几个换行。0 连在一起，1 另起一行，2 中间空一行。不要填增减量。"
              }
            },
            "required": [
              "boundary_id",
              "lines"
            ],
            "additionalProperties": false
          }
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string"
          },
          "maxItems": 0,
          "description": "本次没有可另选的材料，填 []。不用把章节或换行位置当作取材。"
        },
        "purpose": {
          "type": "string",
          "enum": [
            "deliver"
          ],
          "description": "只可填 deliver，交给作者看应用生成的分段预览。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "本次只能交预览，填 false，不传 after_answer。"
        }
      },
      "required": [
        "line_break_changes",
        "used_materials",
        "purpose",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "line_break_changes": [
    {
      "boundary_id": "f1",
      "lines": 0
    },
    {
      "boundary_id": "f2",
      "lines": 1
    },
    {
      "boundary_id": "f3",
      "lines": 2
    }
  ],
  "used_materials": [],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "prose_fragment",
      "status": "delivered",
      "artifact_ref": "D41",
      "position": "第三章《门外》",
      "preview_kind": "应用生成的分段预览",
      "changes": [
        {
          "boundary_id": "f1",
          "before_lines": 2,
          "after_lines": 0,
          "changed": true
        },
        {
          "boundary_id": "f2",
          "before_lines": 0,
          "after_lines": 1,
          "changed": true
        },
        {
          "boundary_id": "f3",
          "before_lines": 1,
          "after_lines": 2,
          "changed": true
        }
      ],
      "production_write_performed": false,
      "summary": "第三章《门外》的分段预览已交付。应用按原文调整了3处换行，字句、标点、空格和未选位置保持不变。未发确认题，正式正文未改。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O41",
  "budget_after": null
}
```

</details>

<a id="tool-45"></a>

### T45　19 独立目录提案

[19 独立目录提案](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L5895) · [原有场景](./2026-12-28-prose-and-structure-tools.md#L3291)

本例条件　挪到第三章之前

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_structure",
    "description": "为本书拟一份独立的卷、章、场目录调整方案。可以先自己试排，也可以交给作者看。只改目录安排，不改写正文。\n作者明确要安排实际目录时用。只查目录、讨论顺序或写大纲时不用。普通开篇、写下一章、插章或补空章，由起稿工具随正文安排位置，不先建目录。\n按作者要的结果选操作和位置。分清新插位置、已有空位和已有对象。考虑调整后读者先知道什么、人物行动和后文能否接上。有依据的影响可以提示，不顺带改文。必须一起生效的变化放在一份方案中。\n按本次给出的操作、目标和去处配对选择。只有一个可选项也要核对作者意图。\n所需对象或位置未列出，先补查相应目录，不改投其他位置。\nat 在所列位置新插或移入一个位置，后续顺序可能改变。into 只填已有空位，不新增位置。两者只选一个。\n要把内容移进空位并留下原位用 move_into。连位置一起移、原处不留空位用 move。两个位置都已有内容且要对调用 swap。\n对照预览核实对象、归属、顺序和空位。内部试排没有交付，交付或发题都没有改变正式目录。正式结果看采用回执。结果不明先回查，不重复提交。",
    "parameters": {
      "type": "object",
      "properties": {
        "operations": {
          "type": "array",
          "minItems": 1,
          "items": {
            "oneOf": [
              {
                "type": "object",
                "properties": {
                  "op": {
                    "type": "string",
                    "enum": [
                      "move"
                    ],
                    "description": "每项只选一种本次可用的目录变化。移动整个位置，已有内容及下属内容一起走，原处不留空位。"
                  },
                  "target_ref": {
                    "type": "string",
                    "enum": [
                      "C6"
                    ],
                    "description": "原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"C6\",\"label\":\"原第六章《回潮》· 第一卷，已在目录\"}]"
                  },
                  "at": {
                    "type": "string",
                    "enum": [
                      "G3"
                    ],
                    "description": "选择要插入的位置，核对所属目录和前后关系。可插入位置（数据）[{\"ref\":\"G3\",\"label\":\"第一卷原第二、三章之间\"}]"
                  }
                },
                "required": [
                  "op",
                  "target_ref",
                  "at"
                ],
                "additionalProperties": false
              },
              {
                "type": "object",
                "properties": {
                  "op": {
                    "type": "string",
                    "enum": [
                      "swap"
                    ],
                    "description": "每项只选一种本次可用的目录变化。交换两个已占位置上的内容。两个位置本身不动。"
                  },
                  "target_ref": {
                    "type": "string",
                    "enum": [
                      "C6"
                    ],
                    "description": "原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"C6\",\"label\":\"原第六章《回潮》· 第一卷，已在目录\"}]"
                  },
                  "other_ref": {
                    "type": "string",
                    "enum": [
                      "C3"
                    ],
                    "description": "选另一处已有内容的同层位置。不能选自身或空位。可交换目标（数据）[{\"ref\":\"C3\",\"label\":\"原第三章《旧港》· 第一卷，已在目录\"}]"
                  }
                },
                "required": [
                  "op",
                  "target_ref",
                  "other_ref"
                ],
                "additionalProperties": false
              },
              {
                "type": "object",
                "properties": {
                  "op": {
                    "type": "string",
                    "enum": [
                      "move_into"
                    ],
                    "description": "每项只选一种本次可用的目录变化。把现有内容移到一个已有空位，原位置变空，两处位置都保留。"
                  },
                  "target_ref": {
                    "type": "string",
                    "enum": [
                      "C6"
                    ],
                    "description": "原样选本项要调整的对象或位置。核对名称、所属目录和当前状态。可选目标（数据）[{\"ref\":\"C6\",\"label\":\"原第六章《回潮》· 第一卷，已在目录\"}]"
                  },
                  "into": {
                    "type": "string",
                    "enum": [
                      "E4"
                    ],
                    "description": "只选已经留出、当前仍空着的同层位置。可填空位（数据）[{\"ref\":\"E4\",\"label\":\"第一卷原第四章位，空位\"}]"
                  }
                },
                "required": [
                  "op",
                  "target_ref",
                  "into"
                ],
                "additionalProperties": false
              }
            ]
          },
          "description": "按希望看到的目录结果列出一项或多项变化。一次新增只写一项，不编排创建和挂接步骤。"
        },
        "purpose": {
          "type": "string",
          "enum": [
            "deliver"
          ],
          "description": "本次只可交给作者，填 deliver。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "本次只交目录预览，填 false，不传 after_answer。"
        }
      },
      "required": [
        "operations",
        "purpose",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "operations": [
    {
      "op": "move",
      "target_ref": "C6",
      "at": "G3"
    }
  ],
  "purpose": "deliver",
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "material_kind": "proposal_receipt",
      "artifact_type": "structure",
      "status": "delivered",
      "artifact_ref": "D53",
      "preview": "拟把第一卷原第六章《回潮》移到原第三章《旧港》之前。原处不留空位，原第三至五章位依次后移一位。",
      "changes": [
        {
          "before": "第六章《回潮》",
          "after": "第三章《回潮》"
        },
        {
          "before": "第三章《旧港》",
          "after": "第四章《旧港》"
        },
        {
          "before": "第四章位空缺",
          "after": "第五章位空缺"
        },
        {
          "before": "第五章",
          "after": "第六章"
        }
      ],
      "production_write_performed": false,
      "summary": "拟把第一卷原第六章《回潮》移到原第三章《旧港》之前。原处不留空位，原第三至五章位依次后移一位。目录方案已交付供作者查看。未发确认题，正式目录未改。"
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": [],
    "next_offset": null
  },
  "error_code": null,
  "message": null,
  "retryable": null,
  "observation_ref": "O53",
  "budget_after": null
}
```

</details>

<a id="tool-46"></a>

### T46　20 查阅作者取舍

[20 查阅作者取舍](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L6123) · [原有场景](./2026-12-28-author-collaboration-tools.md#L147)

本例条件　只提供两类当前资料

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_author_decisions",
    "description": "查本书作者已确定的创作取舍和明确留到以后再决定的事项，核对原意、所指和适用范围。\n作者要核对取舍，或续写、改稿、审读、换会话、准备提问时依据不足，就用本工具。已有完整有效的依据可直接用。查正式正文读原章，找聊天原话回查当前会话。\n传 {} 合查已定和暂缓。看清作者说的是谁、哪一章、什么情形，保留否定、条件和例外。按最新有效的取舍接着写，未涉及的约定照旧。只试一稿不扩大到全书。新方向与旧文有出入时指出衔接处，不自行改动旧文。\n先看 summary 和已查范围。decisions 是当前有效取舍，later 是明确暂缓的问题。题面和备选写法不能当成作者答复。已定留白要遵守，暂缓事项只有影响当前委托、查过仍需作者选择时才主动重提。取舍不证明情节已经发生。ref 用于定位，取材只用写作工具实际提供的材料引用。查阅不授予写权。",
    "parameters": {
      "type": "object",
      "properties": {
        "view": {
          "type": "string",
          "enum": [
            "decisions",
            "later"
          ],
          "description": "decisions 只看已定取舍。later 只看暂缓事项。"
        }
      },
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_author_decisions",
      "summary": "本页读到已定2项，暂缓1项。作者把这件事留到以后再定。原题和选项供核对，不是已定写法。",
      "decisions": [
        {
          "ref": "J1",
          "material_version": "vJ1",
          "data": {
            "statement": "全书最要紧的还是父子。",
            "scope": {
              "kind": "work"
            },
            "source": "作者原话"
          }
        },
        {
          "ref": "J3",
          "material_version": "vJ3",
          "data": {
            "statement": "这章只写他把信收起来，别揭晓信里写了什么。",
            "scope": {
              "kind": "chapter",
              "ref": "C6",
              "label": "第六章《拆信》"
            },
            "source": "作者原话"
          }
        }
      ],
      "later": [
        {
          "ref": "L1",
          "revision_ref": "vL1",
          "data": {
            "statement": "父亲的死因是意外，还是有人动了手脚？",
            "scope": {
              "kind": "work"
            },
            "source": "原题，作者点选稍后决定",
            "options": [
              "意外",
              "有人动了手脚"
            ]
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "J1",
        "material_version": "vJ1"
      },
      {
        "ref": "J3",
        "material_version": "vJ3"
      }
    ],
    "versions": {
      "decisions": "decisions1",
      "later": "later1"
    },
    "coverage": {
      "decisions": "本书，已读完",
      "later": "本书，已读完"
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-47"></a>

### T47　21A 新增作者取舍

[21A 新增作者取舍](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L6236) · [原有场景](./2026-12-28-author-collaboration-tools.md#L845)

本例条件　从两条真实来源中选出一条，限定到章和同名人物

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "record_author_decisions",
    "description": "记下作者这次新说定、以后写作或回改仍要遵守的取舍，包括明确要求保留的空白。只登记取舍，不改正文、大纲或正式档案。\n作者已明确决定就可以记，不必等他说“记住”，也不必再问一次。讨论、举例、台词、猜测、只试一稿或只改眼前这版都不记。改口、撤回、以后再定分别处理。只选稿、纠正一处人物经历或办理入书，不重复记成长期要求。\n一次选同一条作者发言。能分别改口的意思分项，保留所指、否定、条件和例外。分清只改这版、限定某章和全书约定。拿不准是否已经定过，就先查作者取舍。只办明确的部分。\n本次有多条可用发言，选真正作出决定的那一条。不同发言分开提交。\n只限某章却没有对应章可选，先查该章。尚未建章就沿本次委托处理，不能改选全书。\n人物设定要指明是谁。同名先辨人，已有身份即使没有小传也沿用。\n要把以前暂缓的事定下来，先核对原项。不能另记一条绕过原问题。\n简短答复要能核对唯一所指。保留实际答复，不用题面或建议代写作者原话。\n先看 summary，再逐项核对 facts 中的结果、范围和当前效力。只把实际生效的内容说成已记下。未办的说明原因，结果不明先查原回执。按有效取舍继续原委托，不把创作方向说成已经写进书里的事实。",
    "parameters": {
      "type": "object",
      "properties": {
        "author_content_source_ref": {
          "type": "string",
          "enum": [
            "A1",
            "A2"
          ],
          "description": "选本次说定这些取舍的作者发言。本次可选发言（数据）[{\"value\":\"A1\",\"label\":\"本组已提交的答复 · 第六章读稿安排\"},{\"value\":\"A2\",\"label\":\"本组已提交的答复 · 拆信限制\"}]"
        },
        "items": {
          "type": "array",
          "minItems": 1,
          "description": "同一发言中的新决定，一项也放在数组里。一项只记一件可以独立改变的事。",
          "items": {
            "type": "object",
            "properties": {
              "statement": {
                "type": "object",
                "description": "选择这项决定的连续原话。只选决定，保留理解它所需的上下文。",
                "properties": {
                  "quote": {
                    "type": "string",
                    "minLength": 1,
                    "description": "从所选发言中原样选取，不能概括、拼接或删掉限定。"
                  },
                  "occurrence": {
                    "type": "integer",
                    "minimum": 1,
                    "description": "相同引文重复时，填它在整条发言中第几次出现，从 1 开始，重叠也计入。"
                  }
                },
                "required": [
                  "quote"
                ],
                "additionalProperties": false
              },
              "scope": {
                "type": "string",
                "enum": [
                  "work",
                  "C6"
                ],
                "description": "只在确属全书约定时选 work。只限一章且以后回改仍要遵守，选对应章。本次可选章节（数据）[{\"value\":\"C6\",\"label\":\"第六章《拆信》\"}]"
              },
              "subject": {
                "description": "有明确对象时指明所指。作品方向等没有特定对象的取舍省略。",
                "oneOf": [
                  {
                    "type": "object",
                    "properties": {
                      "ref": {
                        "type": "string",
                        "enum": [
                          "P1",
                          "P2",
                          "K1"
                        ],
                        "description": "选已核实的对象。已有身份不要按姓名另建。本次可选对象（数据）[{\"value\":\"P1\",\"label\":\"沈砚，收信人\"},{\"value\":\"P2\",\"label\":\"沈砚，县衙书吏\"},{\"value\":\"K1\",\"label\":\"资料《旧渡口》\"}]"
                      }
                    },
                    "required": [
                      "ref"
                    ],
                    "additionalProperties": false
                  },
                  {
                    "type": "object",
                    "properties": {
                      "new_person": {
                        "type": "string",
                        "minLength": 1,
                        "description": "仅作者这次明确引入新人时，填本条发言中的姓名或称呼原字。不能用代词、题面或自己补的名字。"
                      },
                      "occurrence": {
                        "type": "integer",
                        "minimum": 1,
                        "description": "同名无法定位或多项需指明同一处称呼时，填它在整条发言中第几次出现，从 1 开始，按不重叠的称呼计数。同一人沿用同一处。"
                      }
                    },
                    "required": [
                      "new_person"
                    ],
                    "additionalProperties": false
                  }
                ]
              }
            },
            "required": [
              "statement",
              "scope"
            ],
            "additionalProperties": false
          }
        }
      },
      "required": [
        "author_content_source_ref",
        "items"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "author_content_source_ref": "A2",
  "items": [
    {
      "statement": {
        "quote": "只在第六章，收信的沈砚不能拆信，以后改这章也照办。"
      },
      "scope": "C6",
      "subject": {
        "ref": "P1"
      }
    }
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "record_author_decisions",
      "summary": "本次新增1项，均已生效。未改正式作品。此项仅在第六章《拆信》适用。未改动其他取舍。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J3",
          "revision_ref": "V3",
          "statement": "只在第六章，收信的沈砚不能拆信，以后改这章也照办。",
          "scope": {
            "kind": "chapter",
            "ref": "C6",
            "label": "第六章《拆信》"
          },
          "subject": {
            "ref": "P1"
          }
        }
      ]
    },
    "source_refs": [
      {
        "ref": "J3",
        "material_version": "V3"
      }
    ],
    "versions": {
      "decisions": "B2"
    },
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

</details>

<a id="tool-48"></a>

### T48　21B 修订作者取舍

[21B 修订作者取舍](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L6363) · [原有场景](./2026-12-28-author-collaboration-tools.md#L1562)

本例条件　主题和人物走向原来混在一条

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_author_decisions",
    "description": "按作者这次明确的改口，修订本书已经生效的取舍。只改指定内容，沿用原对象和适用范围，保留其余约定。不会改动正式正文、大纲或人物档案。\n已有决定要换成新决定时用。只试一稿、只改稿件或讨论可能性，不改取舍。新的取舍和暂缓事项的首次定案用新增。只取消旧要求用撤回。要换对象或改变适用范围，不能只改这项的文字。\n一次处理同一条作者发言。对照当前有效原项，一项只列一次。新说法从本次发言选，旧内容从该项当前原话选。保留否定、条件和例外。拿不准时先核对。修订受阻时，不要另建、先撤后建或改投同名对象。\n本次已绑定作者发言（数据）当前委托的主输入\n整项都要换时，replace 填 whole，不传 keep。原本就分开记录的其他取舍不用列。\n只改原项中的一部分，replace 选被替代的旧原话，keep 逐项选仍独立成立的旧原话。不能只替换标点，也不能漏掉仍有效的意思。\n本次只能独立保留旧取舍。旧条件无法分开时不要拆成单独要求，也不要改用整项覆盖。\n未列出的目标先查作者取舍，读全当前有效项后再选。\n先看 summary，再逐项核对 facts 中改了什么、什么仍有效、哪些没办。保留项不算作者新作的决定。结果不明先查原回执。按有效取舍接着完成委托，发现旧文需要衔接时指出具体位置，不自行回改。",
    "parameters": {
      "type": "object",
      "properties": {
        "items": {
          "type": "array",
          "minItems": 1,
          "description": "同一条发言中的修订，一项也放进数组。只列作者明确改变的目标。",
          "items": {
            "type": "object",
            "properties": {
              "target_ref": {
                "type": "string",
                "enum": [
                  "J1",
                  "J3"
                ],
                "description": "选要改的当前有效取舍。对象和范围沿用原项。本次可选取舍（数据）[{\"value\":\"J1\",\"label\":\"全书 · 全书最要紧的是父子，我想让儿子越查越恨父亲。\"},{\"value\":\"J3\",\"label\":\"全书 · 父亲为什么离家，永远不直接揭晓。\"}]"
              },
              "statement": {
                "type": "object",
                "description": "选本次作者发言中能说明新决定的连续原话。",
                "properties": {
                  "quote": {
                    "type": "string",
                    "minLength": 1,
                    "description": "原样选取，保留所指、否定、条件和例外，不改写、不拼接。"
                  },
                  "occurrence": {
                    "type": "integer",
                    "minimum": 1,
                    "description": "引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"
                  }
                },
                "required": [
                  "quote"
                ],
                "additionalProperties": false
              },
              "replace": {
                "description": "whole 表示这条原决定整体被替代。局部修订时选原项中被替代的连续原话。"
              },
              "keep": {
                "type": "array",
                "minItems": 1,
                "uniqueItems": true,
                "description": "逐项选原项中仍有效的部分，保留必要语境。与被替代部分不能重叠，不能整条照留。",
                "items": {
                  "type": "object",
                  "properties": {
                    "quote": {
                      "type": "string",
                      "minLength": 1,
                      "description": "只从目标当前的 statement 里原样选取。"
                    },
                    "occurrence": {
                      "type": "integer",
                      "minimum": 1,
                      "description": "旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"
                    }
                  },
                  "required": [
                    "quote"
                  ],
                  "additionalProperties": false
                }
              }
            },
            "required": [
              "target_ref",
              "statement",
              "replace"
            ],
            "additionalProperties": false,
            "oneOf": [
              {
                "properties": {
                  "replace": {
                    "type": "string",
                    "enum": [
                      "whole"
                    ]
                  }
                },
                "not": {
                  "required": [
                    "keep"
                  ]
                }
              },
              {
                "properties": {
                  "replace": {
                    "type": "object",
                    "properties": {
                      "quote": {
                        "type": "string",
                        "minLength": 1,
                        "description": "只从目标当前的 statement 里原样选取。"
                      },
                      "occurrence": {
                        "type": "integer",
                        "minimum": 1,
                        "description": "旧引文重复时，填它在这条旧 statement 中第几次出现，从 1 开始，重叠也计入。"
                      }
                    },
                    "required": [
                      "quote"
                    ],
                    "additionalProperties": false
                  }
                },
                "required": [
                  "keep"
                ]
              }
            ]
          }
        }
      },
      "required": [
        "items"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "items": [
    {
      "target_ref": "J1",
      "statement": {
        "quote": "儿子越查越舍不得恨父亲。"
      },
      "replace": {
        "quote": "我想让儿子越查越恨父亲。"
      },
      "keep": [
        {
          "quote": "全书最要紧的是父子"
        }
      ]
    }
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_author_decisions",
      "summary": "已修订1项，另保留1项原有取舍。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": true,
          "decision_ref": "J1",
          "previous_ref": "J1v1",
          "revision_ref": "J1v2",
          "statement": "儿子越查越舍不得恨父亲。",
          "scope": {
            "kind": "work"
          },
          "retained": [
            {
              "decision_ref": "J8",
              "revision_ref": "J8v1",
              "active": true,
              "statement": "全书最要紧的是父子",
              "scope": {
                "kind": "work"
              },
              "retained_from": "J1v1"
            }
          ]
        }
      ]
    },
    "source_refs": [
      {
        "ref": "J1",
        "material_version": "J1v2"
      },
      {
        "ref": "J8",
        "material_version": "J8v1"
      }
    ],
    "versions": {
      "decisions": "B2"
    },
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

</details>

<a id="tool-49"></a>

### T49　21C 撤回作者取舍

[21C 撤回作者取舍](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L6496) · [原有场景](./2026-12-28-author-collaboration-tools.md#L2275)

本例条件　整项撤回，结局重新开放

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "withdraw_author_decisions",
    "description": "按作者这次明确的要求，整项或局部撤回指定的有效取舍，让撤回的内容停止约束本书后续创作。保留原话和历史，不改正式正文、大纲、人物小传或稿件。\n作者取消原要求，或明确指出某条意见被误记为长期要求时使用。只试一稿、这次例外、暂时不写、舍弃一稿或讨论可能性，都不据此撤回。已有替代决定用修订。只撤下尚未决定的问题，用暂缓事项的撤下入口。\n一次只用同一条作者发言。核对原项的对象、范围、条件和例外，只选明确要撤的目标。所指不清先查。仍有影响本次办理的歧义时，只问这一处。不能用新增、改写或撤回同名项代替。\n本次已绑定作者发言（数据）当前委托的主输入\n整项撤回填 whole，不传 keep。只撤所选目标，不能按列表位置或最近一批代选。\n本次只可整项撤回。只想撤一部分时不要提交整项。\n缺目标时先查作者取舍，读全当前有效项。没查到不代表已经撤回。\n先看 summary，再按 facts 逐项核对。committed 且 active=false 表示撤回已生效。看 retained 确认哪些仍有效。撤回不确立相反结论，不恢复更早版本，也不自动转为暂缓。有未办项时只处理未办项，结果不明先查原回执。按仍有效的依据继续原委托。",
    "parameters": {
      "type": "object",
      "properties": {
        "items": {
          "type": "array",
          "minItems": 1,
          "description": "按本次发言中的撤回要求分组，只有一组也放进数组。",
          "items": {
            "type": "object",
            "properties": {
              "statement": {
                "type": "object",
                "description": "从本次作者发言中选出能说明这组撤回意图和所指的原话。不能只抄旧要求。",
                "properties": {
                  "quote": {
                    "type": "string",
                    "minLength": 1,
                    "description": "原样选取连续原话，保留对象、范围、否定和例外，不概括或拼接。"
                  },
                  "occurrence": {
                    "type": "integer",
                    "minimum": 1,
                    "description": "引文重复时，填在整条本次发言中第几次出现，从 1 开始，重叠也计入。"
                  }
                },
                "required": [
                  "quote"
                ],
                "additionalProperties": false
              },
              "target_refs": {
                "type": "array",
                "minItems": 1,
                "uniqueItems": true,
                "description": "只列这段原话明确指向的有效取舍，一项也用数组。本次可选取舍（数据）[{\"value\":\"J1\",\"label\":\"全书 · 儿子最后必须原谅父亲。\"}]",
                "items": {
                  "type": "string",
                  "enum": [
                    "J1"
                  ]
                }
              },
              "withdraw": {
                "type": "string",
                "enum": [
                  "whole"
                ],
                "description": "whole 只撤回列出的整项。"
              }
            },
            "required": [
              "statement",
              "target_refs",
              "withdraw"
            ],
            "additionalProperties": false
          }
        }
      },
      "required": [
        "items"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "items": [
    {
      "statement": {
        "quote": "取消儿子最后必须原谅父亲这条要求。"
      },
      "target_refs": [
        "J1"
      ],
      "withdraw": "whole"
    }
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_author_decisions",
      "summary": "已撤回1项。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "active": false,
          "decision_ref": "J1",
          "previous_ref": "J1v1",
          "revision_ref": "J1v2",
          "scope": {
            "kind": "work"
          },
          "withdrawn": [
            "儿子最后必须原谅父亲。"
          ]
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-50"></a>

### T50　22A 记录暂缓事项

[22A 记录暂缓事项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L6629) · [原有场景](./2026-12-28-author-collaboration-tools.md#L3210)

本例条件　无题无稿，留到具体场景再决定

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "defer_author_choice",
    "description": "记下作者明确留到以后再决定的具体选择，保留原意、适用范围和相关依据，方便以后接着讨论。不替作者选答案，不改已定取舍、稿件或正式作品。\n作者确实把选择推迟时才用。已决定怎样留白就按决定写。没回答、跳过、只想讨论、保留稿件、暂不入书或中断，都不能单凭这些记为暂缓。作者点“稍后决定”已办妥的，不重复记。\n一次用同一条作者发言。能分别决定的事分开，几份稿只等一次选择就合在一项。保留作者说的条件和再谈时机。疑似已有同一事项先查，能确认是原项就沿用。不要为登记先发题或造稿。\n本次已绑定作者发言（数据）当前委托的主输入\n本次只能按原话和适用范围登记。\n没有原题或稿件也能记。原话要说清待选的事和暂缓意愿，适用范围与再谈时机分开。\n缺少对应的章、原题或稿件时，先核对已有资料，不能改成全书问题来绕过。\n先看 summary，再按 facts 核对哪些已记、哪些未办。暂缓内容不能当成事实、答案或写入授权。能保留分歧并完成委托就继续。到作者指定的时机或下一步必须选边时，先核现有依据，只重提仍需决定的部分。",
    "parameters": {
      "type": "object",
      "properties": {
        "items": {
          "type": "array",
          "minItems": 1,
          "description": "同一发言里的暂缓要求，一项也放进数组。只列明确推迟的选择。",
          "items": {
            "type": "object",
            "properties": {
              "statement": {
                "type": "object",
                "description": "选作者这次说要以后再定的连续原话，保留所指、条件和再谈时机。",
                "properties": {
                  "quote": {
                    "type": "string",
                    "minLength": 1,
                    "description": "从本次发言中原样选取。不要抄题面或用自己的概括替代。"
                  },
                  "occurrence": {
                    "type": "integer",
                    "minimum": 1,
                    "description": "引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"
                  }
                },
                "required": [
                  "quote"
                ],
                "additionalProperties": false
              },
              "scope": {
                "type": "string",
                "enum": [
                  "work"
                ],
                "description": "独立问题用 work 表示本书层面的选择。"
              }
            },
            "required": [
              "statement",
              "scope"
            ],
            "additionalProperties": false
          }
        }
      },
      "required": [
        "items"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "items": [
    {
      "statement": {
        "quote": "船家去哪天接沈砚，留到写第二天的场景时再定。"
      },
      "scope": "work"
    }
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "defer_author_choice",
      "summary": "已记下1件暂缓事项，答案仍未定。未改正式作品。",
      "facts": [
        {
          "outcome": "committed",
          "state": "deferred",
          "later_ref": "L1",
          "revision_ref": "L1v1",
          "statement": "船家去哪天接沈砚，留到写第二天的场景时再定。",
          "source": "作者原话",
          "scope": {
            "kind": "work"
          }
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-51"></a>

### T51　22B 撤下暂缓事项

[22B 撤下暂缓事项](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L6767) · [原有场景](./2026-12-28-author-collaboration-tools.md#L3908)

本例条件　撤下一项，原问题没有答案

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "withdraw_deferred_choice",
    "description": "按作者这次的明确要求，从本书“稍后决定”中撤下不再需要决定的事项。保留原问题、来历和相关稿件，不替作者作答。\n只有作者明确表示这件事今后也不用再作选择时才用。改天再谈、今天别问、跳过、试写或仅取消提醒，都保留原项。已有答案或稿件处置时核对实际结果，不重复撤下。取消已定要求用撤回作者取舍。\n一次用同一条作者发言。先认准当前仍暂缓的事项。选本次撤下的原话和对应事项，保留否定、条件和例外。所指不清先查，仍影响办理时只问有歧义的部分。\n本次已绑定作者发言（数据）当前委托的主输入\n目标没列出时先查作者取舍的暂缓部分。未查到不代表已撤下。\n先看 summary，再按 facts 核对每项结果。withdrawn 表示已撤下，resolved 表示已有解决依据，deferred 表示仍待决定。只补办未办项，结果不明先查原回执。已撤下的事项不再按旧约定重提。撤下不等于选稿、改正文或认定情节。",
    "parameters": {
      "type": "object",
      "properties": {
        "items": {
          "type": "array",
          "minItems": 1,
          "description": "按同一条发言里的撤下要求分组，一组也用数组。",
          "items": {
            "type": "object",
            "properties": {
              "statement": {
                "type": "object",
                "description": "只选作者这次明确表示不再需要决定的连续原话。",
                "properties": {
                  "quote": {
                    "type": "string",
                    "minLength": 1,
                    "description": "原样选取，带上所指和限制。不要抄原题、旧要求或自己的解释。"
                  },
                  "occurrence": {
                    "type": "integer",
                    "minimum": 1,
                    "description": "引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"
                  }
                },
                "required": [
                  "quote"
                ],
                "additionalProperties": false
              },
              "later_refs": {
                "type": "array",
                "minItems": 1,
                "uniqueItems": true,
                "description": "只选这段原话明确指向的暂缓事项，一件也用数组。本次可选事项（数据）[{\"value\":\"L1\",\"label\":\"父亲究竟怎么死的？ · 原约定返乡时再谈\"}]",
                "items": {
                  "type": "string",
                  "enum": [
                    "L1"
                  ]
                }
              }
            },
            "required": [
              "statement",
              "later_refs"
            ],
            "additionalProperties": false
          }
        }
      },
      "required": [
        "items"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "items": [
    {
      "statement": {
        "quote": "父亲死因这件事不用再决定了，把这条从稍后决定里撤下。"
      },
      "later_refs": [
        "L1"
      ]
    }
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "withdraw_deferred_choice",
      "summary": "已撤下“父亲的死因”，不再按原约定重提。没有产生答案。",
      "facts": [
        {
          "later_ref": "L1",
          "topic": "父亲的死因",
          "outcome": "committed",
          "state": "withdrawn",
          "previous_ref": "L1v1",
          "revision_ref": "L1v2"
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-52"></a>

### T52　22C 调整暂缓事项的再谈时机

[22C 调整暂缓事项的再谈时机](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L6887) · [原有场景](./2026-12-28-author-collaboration-tools.md#L4634)

本例条件　仅取消原约定，问题等作者再提

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "revise_deferred_timing",
    "description": "按作者明确的新约定，更新已有暂缓事项下次何时再谈。保留同一问题、原有范围和原件，答案仍未定。\n只在作者改变了以后再谈的约定时使用。只说今天先不谈就沿本次委托处理。放弃原问题、作出决定、改变问题内容或选稿范围时不用本工具。\n选准原事项和这次的新约定。照录必要原话，保留条件和例外，不推算日期、章号或剧情结果。\n多条发言分别提交，选择这次改变时机的那一条。\n同一句约定明确覆盖多项时可一起列出。其他事项保留原时机。\n改变时机不等于答题或解除创作依赖。请按实际回执核对原题等待状态。\n原事项未提供时先查暂缓事项。不能先撤下再重记。\n核对回执中的原问题、当前时机和是否仍未定。成功后按新约定接续，不再按旧时机催问。提前遇到必须选择的分歧，先核实依据，不能擅自选边。未核实更新时不要声称已经改好。",
    "parameters": {
      "type": "object",
      "properties": {
        "author_content_source_ref": {
          "type": "string",
          "enum": [
            "A1",
            "A2"
          ],
          "description": "选作者这次明确改变再谈时机的发言。本次可选发言（数据）[{\"value\":\"A1\",\"label\":\"本次委托 · 父亲的死因\"},{\"value\":\"A2\",\"label\":\"已提交答复 · 当票\"}]"
        },
        "items": {
          "type": "array",
          "minItems": 1,
          "description": "同一发言里按新的再谈约定分组，一组也用数组。",
          "items": {
            "type": "object",
            "properties": {
              "timing": {
                "type": "object",
                "description": "选改变再谈时机的连续原话。取消原时机但仍要保留问题时，带上保留的意思。",
                "properties": {
                  "quote": {
                    "type": "string",
                    "minLength": 1,
                    "description": "从这条作者发言中原样选取，不改写、不补足时间。"
                  },
                  "occurrence": {
                    "type": "integer",
                    "minimum": 1,
                    "description": "引文重复时，填在整条发言中第几次出现，从 1 开始，重叠也计入。"
                  }
                },
                "required": [
                  "quote"
                ],
                "additionalProperties": false
              },
              "later_refs": {
                "type": "array",
                "minItems": 1,
                "uniqueItems": true,
                "description": "只选要修改再谈时机的原事项，一件也用数组。本次可选事项（数据）[{\"value\":\"L1\",\"label\":\"父亲的死因 · 母亲去世后再谈\"},{\"value\":\"L6\",\"label\":\"是否交票 · 进当铺再谈\"}]",
                "items": {
                  "type": "string",
                  "enum": [
                    "L1",
                    "L6"
                  ]
                }
              }
            },
            "required": [
              "timing",
              "later_refs"
            ],
            "additionalProperties": false
          }
        }
      },
      "required": [
        "author_content_source_ref",
        "items"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "author_content_source_ref": "A1",
  "items": [
    {
      "timing": {
        "quote": "不用等母亲去世了，死因这个问题留着，等我自己提。"
      },
      "later_refs": [
        "L1"
      ]
    }
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "revise_deferred_timing",
      "summary": "已取消原来的再谈时机，问题仍保留。等作者自己再提。",
      "facts": [
        {
          "later_ref": "L1",
          "topic": "父亲的死因",
          "outcome": "committed",
          "state": "deferred",
          "previous_ref": "L1v2",
          "revision_ref": "L1v3",
          "timing": {
            "quote": "不用等母亲去世了，死因这个问题留着，等我自己提。"
          }
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O11",
  "budget_after": null
}
```

</details>

<a id="tool-53"></a>

### T53　23A 提出创作问题

[23A 提出创作问题](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L6953) · [原有场景](./2026-12-28-author-collaboration-tools.md#L4779)

本例条件　普通单题，允许作者自己说

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "ask_author",
    "description": "向作者提出一件需要他亲自选择或说明的创作问题。可以请他自由回答，也可以给出不同写法和影响。附稿只供讨论，不办理正式采用或舍弃。\n作者要求采访、亲选或先问再写时照办。其余时候先看委托、有效取舍和原文。能查清就查，能在授权内写好就写。只有继续会替作者作出保留的选择或违背约束时，才停下受影响的部分。只要建议、比较或试写时，直接完成要求。\n一题只问一件事。用具体人物、场景和后果说清分歧。适合推荐时说明倾向和理由，允许作者另答。先分清已知事实和可能的写法。已经回答或不再成立的问题不重问，正在等答的题不重复发。\n现在只问一题并等答，填 question 和 after_answer，不填 mode。不要先登记再等同一道题。\n一次要准备多题时，逐题用 mode=register，可以同批提出。先核对每题回执，缺哪题只补哪题。后题须等答案才能拟定，或作者要求答后才问，就先问前题再判断。\n自由答复、部分发送或暂存后插话时，即使原定 finish 也要读完实际输入再判断。只问仍缺的内容。\n先看 summary 和实际题目。已登记、正在等待和收到答复是不同结果。只用作者实际提交的内容。未答、跳过和暂缓都不代表同意。答后结合原委托与最新补充，接着完成还欠的工作。",
    "parameters": {
      "type": "object",
      "properties": {
        "question": {
          "type": "string",
          "minLength": 1,
          "description": "直接写给作者看。问一个具体选择或缺失的意图，不要夹带其他决定或内部编号。"
        },
        "replies": {
          "type": "array",
          "minItems": 1,
          "description": "有助于选择时才给选项。开放题省略，始终允许自由回答。",
          "items": {
            "type": "object",
            "properties": {
              "answer": {
                "type": "string",
                "minLength": 1,
                "description": "作者点选后实际提交的回答。单独读就能回答题干，只表达这一项选择。"
              },
              "effect": {
                "type": "string",
                "minLength": 1,
                "description": "用一句话说明这种写法对人物、情节或读者体验的影响。它不属于作者答复，也不执行操作。"
              }
            },
            "required": [
              "answer"
            ],
            "additionalProperties": false
          }
        },
        "after_answer": {
          "type": "string",
          "enum": [
            "continue",
            "finish"
          ],
          "description": "continue 表示答后还要写、改、回应或根据答案判断下一步。finish 只在收齐选择就完成原委托时用。若可直接结束，你将没有下一次回复机会。"
        },
        "mode": {
          "type": "string",
          "enum": [
            "register"
          ],
          "description": "register 只登记本题，不等答，不填 after_answer。"
        },
        "independent": {
          "type": "boolean",
          "description": "前题暂时跳过时，这题仍能独立回答就填 true，依赖前题填 false。不要把排列顺序当成依赖。"
        }
      },
      "additionalProperties": false,
      "oneOf": [
        {
          "required": [
            "question",
            "after_answer"
          ],
          "not": {
            "anyOf": [
              {
                "required": [
                  "mode"
                ]
              },
              {
                "required": [
                  "independent"
                ]
              }
            ]
          }
        },
        {
          "required": [
            "question",
            "mode"
          ],
          "properties": {
            "mode": {
              "enum": [
                "register"
              ]
            }
          },
          "not": {
            "anyOf": [
              {
                "required": [
                  "after_answer"
                ]
              }
            ]
          }
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "question": "老周展开那张空票时，认出是谁的笔迹了吗？",
  "after_answer": "continue"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "ask_author",
      "summary": "本题已登记，已请求等待作者答复。请勿重复提问。",
      "status": "open",
      "question_ref": "Q7",
      "question_refs": [
        "Q7"
      ],
      "after_answer": "continue",
      "wait": "awaiting_author"
    },
    "source_refs": [
      {
        "ref": "Q7"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-54"></a>

### T54　23B 请求正式确认

[23B 请求正式确认](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7111) · [原有场景](./2026-12-28-author-collaboration-tools.md#L5967)

本例条件　两个结尾只选一个，答后还要续写

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "request_delivery_confirmation",
    "description": "请作者正式决定是否采用已经交付的原稿。应用按实际版本生成确认题并等答。发题不会写入作品或舍弃稿件。\n只在作者现在需要决定是否正式写入、原件已备齐且尚未作出决定时用。试读、比较、征求改法或选一稿继续打磨时不用。已经明确授权就按原话办理，已经办过就核对结果。\n核对作者所指的内容、版本和写入范围。需要建议时，在对话中说清不同写法对人物和后文的影响。一次只请求同一组决定。无需写题面、选项或另行等答。\n新增确认用 material_refs 按呈现顺序选稿。只有一份时不填 confirmation_mode。\n本次新增确认选多份时只能择一，填 confirmation_mode=choose_one。不要借此处理可分别决定的事项。\n择一必须包括这次要选的全部版本。选定一稿不会自动舍弃其余稿。\n同名稿按来源、改动和实际内容分清。阅读时打开的稿件不代表作者已选。\n先看 summary，核对实际登记的问题、所指稿件和未办项。等答期间不替作者选。答后按各项真实回执继续，未选、未答或只讨论都不表示同意。",
    "parameters": {
      "type": "object",
      "properties": {
        "material_refs": {
          "type": "array",
          "minItems": 1,
          "uniqueItems": true,
          "items": {
            "type": "string",
            "enum": [
              "D2",
              "D3"
            ]
          },
          "description": "选本次新增确认的原件，单份也用数组，按呈现顺序列出，不重复。本次可选原件（数据）[{\"value\":\"D2\",\"label\":\"第六章《归灯》第一稿，来自初次交稿，拟替换整章正文\"},{\"value\":\"D3\",\"label\":\"第六章《归灯》第二稿，沿第一稿修订，拟替换整章正文\"}]"
        },
        "confirmation_mode": {
          "type": "string",
          "enum": [
            "choose_one"
          ],
          "description": "choose_one 用一道题从互斥的几稿中选一稿正式采用。"
        },
        "after_answer": {
          "type": "string",
          "enum": [
            "continue",
            "finish"
          ],
          "description": "continue 表示答后还要核对、说明、改稿、续写或根据结果再判断。finish 只在收齐决定就完成委托时用，直接结束后你将无法再回复。"
        }
      },
      "required": [
        "after_answer",
        "material_refs"
      ],
      "additionalProperties": false,
      "oneOf": [
        {
          "required": [
            "material_refs"
          ],
          "properties": {
            "material_refs": {
              "maxItems": 1
            }
          },
          "not": {
            "required": [
              "confirmation_mode"
            ]
          }
        },
        {
          "required": [
            "material_refs",
            "confirmation_mode"
          ],
          "properties": {
            "material_refs": {
              "minItems": 2
            }
          }
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "material_refs": [
    "D2",
    "D3"
  ],
  "confirmation_mode": "choose_one",
  "after_answer": "continue"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "request_delivery_confirmation",
      "summary": "已为《归灯》第一稿和第二稿登记一道择一确认题，已请求等答。未写入作品，未舍弃任何一稿。正在等待《归灯》选稿题。尚未收到本题答复。",
      "status": "open",
      "question_ref": "Q5",
      "question_refs": [
        "Q5"
      ],
      "material_refs": [
        "D2",
        "D3"
      ],
      "confirmation_mode": "choose_one",
      "after_answer": "continue",
      "wait": "awaiting_author",
      "production_write_performed": false
    },
    "source_refs": [
      {
        "ref": "Q5"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

</details>

<a id="tool-55"></a>

### T55　24 处理已有未决问题

[24 处理已有未决问题](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7267) · [原有场景](./2026-12-28-author-collaboration-tools.md#L6682)

本例条件　作者用主输入直接答题

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "resolve_author_question",
    "description": "根据作者刚在主对话发来的补充，处理已经提出、仍待决定的问题。只改这条消息确实影响的题。\n先对照原委托、原题和作者完整原话。只有原题的答案、前提、可选写法、影响说明或是否仍需等答确实改变时才调用。无关补充、试探和含糊说法不关题，继续能独立完成的工作。\n一次列出同一条消息影响的题，每题只列一次。只选本次提供的题和做法。不重抄作者原话，不替作者点选，不用关题代替改稿、暂缓或正式处置。\n作者明确回答了原问题才用 answered。整道题的前提已消失才用 obsolete，并说明原因。排除一个选项不等于选中另一个，也不一定让原问题失效。\n作者允许你决定，而且你已经选定具体写法时，用 agent_decided 写明安排。作者还要亲选时不能代定。\n作者已看过的题不能暗改选项。仍要亲选且原题已无法满足要求时，用 ask_author 的 replace_question_ref 一次换题，不要先关。\n先看 summary 和剩余问题。分清作者答了什么、哪些题已不再适用、哪些安排出自你。仍需作者选择的部分先保留，按原委托和最新补充继续。关题不代表作品已经改变。",
    "parameters": {
      "type": "object",
      "properties": {
        "resolutions": {
          "type": "array",
          "minItems": 1,
          "maxItems": 1,
          "uniqueItems": true,
          "items": {
            "type": "object",
            "properties": {
              "question_ref": {
                "type": "string",
                "enum": [
                  "Q1"
                ],
                "description": "按题意选择本次要处理的原题。本次可选问题（数据）[{\"value\":\"Q1\",\"label\":\"女儿当晚在家吗？（已展示）\"}]"
              },
              "outcome": {
                "type": "string",
                "enum": [
                  "answered",
                  "obsolete",
                  "agent_decided"
                ],
                "description": "answered 表示作者已明确回答，原话由应用关联。obsolete 表示整道普通题的前提已消失，填写 reason。agent_decided 表示你已受托选定写法，填写 arrangement。"
              },
              "reason": {
                "type": "string",
                "minLength": 1,
                "description": "说明这道题的哪个前提已经改变。不要代拟答案。"
              },
              "arrangement": {
                "type": "string",
                "minLength": 1,
                "description": "写你在委托内已选定的具体安排，不要说成作者原话。"
              }
            },
            "required": [
              "question_ref",
              "outcome"
            ],
            "additionalProperties": false,
            "oneOf": [
              {
                "properties": {
                  "outcome": {
                    "enum": [
                      "answered"
                    ]
                  }
                },
                "not": {
                  "anyOf": [
                    {
                      "required": [
                        "reason"
                      ]
                    },
                    {
                      "required": [
                        "arrangement"
                      ]
                    }
                  ]
                }
              },
              {
                "properties": {
                  "outcome": {
                    "enum": [
                      "obsolete"
                    ]
                  }
                },
                "required": [
                  "reason"
                ],
                "not": {
                  "anyOf": [
                    {
                      "required": [
                        "arrangement"
                      ]
                    }
                  ]
                }
              },
              {
                "properties": {
                  "outcome": {
                    "enum": [
                      "agent_decided"
                    ]
                  }
                },
                "required": [
                  "arrangement"
                ],
                "not": {
                  "anyOf": [
                    {
                      "required": [
                        "reason"
                      ]
                    }
                  ]
                }
              }
            ]
          },
          "description": "只处理本次消息改变的这道题。没有变化就不调用。"
        }
      },
      "required": [
        "resolutions"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "resolutions": [
    {
      "question_ref": "Q1",
      "outcome": "answered"
    }
  ]
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "resolve_author_question",
      "summary": "女儿是否在家已关联本次作者原话，不再等答。本组已无待答题。请核对原委托还有哪些工作。",
      "resolved": [
        "Q1"
      ],
      "remaining": [],
      "production_write_performed": false
    },
    "source_refs": [
      {
        "ref": "Q1"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-56"></a>

### T56　25A 查找交付稿

[25A 查找交付稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7447) · [原有场景](./2026-12-28-delivery-and-formal-work-tools.md#L167)

本例条件　只记得题名，找到两份同名修订稿

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "search_deliveries",
    "description": "在本书已经交给作者的稿件中找原件。返回能辨认不同稿件的线索和原件引用，供你选择要读的版本。\n不知道作者指哪份稿、需要找早稿或比较不同写法时用。已有准确引用就直接用 read_delivery。找书中已写的情节查正式正文，找当前对话里的原话查会话记录。\n先用最能认出这份稿的一条线索。按文字找时选原题名或稿中可能连在一起的短句。查不到可换短些的原词或别称，不要把整段要求拼成检索词。\n按 matches 核对目标、交付时间、来源和版本来路。命中片段只供定位。要核实内容，按 artifact_ref 读原件。不要默认选最新稿，也不要把交付稿当成正式前情或作者授权。",
    "parameters": {
      "type": "object",
      "properties": {
        "query": {
          "type": "string",
          "minLength": 1,
          "maxLength": 160,
          "description": "输入一段连续的题名或稿件原词。空格也按原文查，不表示多个条件。"
        }
      },
      "additionalProperties": false,
      "required": [
        "query"
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "query": "归灯（修订稿）"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "search_deliveries",
      "summary": "本页找到2份交付稿。按各份线索辨认，不按列表位置选稿。有同名或片段相同的稿件。请对照交付时间、目标和修订来源，必要时分别读原件。本次条件下可核实的命中已返回完。要核对稿件内容、手改或实际处置，用 read_delivery 读取所选原件。",
      "material_kind": "delivery_search",
      "query": "归灯（修订稿）",
      "matches": [
        {
          "artifact_ref": "D3",
          "artifact_type": "prose_fragment",
          "title": "归灯（修订稿）",
          "source_delivered_at": "2026-12-26T14:25:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "归灯（修订稿）",
          "match_in": "题名",
          "draft_number": 3,
          "revision_source": {
            "artifact_ref": "D2",
            "draft_number": 2
          }
        },
        {
          "artifact_ref": "D2",
          "artifact_type": "prose_fragment",
          "title": "归灯（修订稿）",
          "source_delivered_at": "2026-12-26T14:17:00+08:00",
          "source": "渡口改稿",
          "target": "交付时全书第 37 章，现为第 38 章",
          "snippet": "归灯（修订稿）",
          "match_in": "题名",
          "draft_number": 2,
          "revision_source": {
            "artifact_ref": "D1",
            "draft_number": 1
          }
        }
      ]
    },
    "source_refs": [],
    "versions": {},
    "coverage": {
      "scope": "本书交付稿，题名或可见内容含“归灯（修订稿）”",
      "returned": 2,
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-57"></a>

### T57　25B 查阅指定稿件

[25B 查阅指定稿件](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7577) · [原有场景](./2026-12-28-delivery-and-formal-work-tools.md#L1298)

本例条件　只核作者画出的选段

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "read_delivery",
    "description": "读本书指定稿件的实际内容，核对版本、来路和已知结果。一次读一份。读稿不会选定底稿、改稿或写入作品。\n需要核对原句、比较写法或沿稿继续时用。已有本次所需的同版原文就直接用。还不知道是哪份交付稿，先用 search_deliveries 找。要知道书里现在怎样写，另查正式正文或相应档案。\n按作者所指选稿，通常只填一个引用。默认读内容。比较时分别读，分清哪份保留、哪份只供参考。不要按同名、稿号或先后顺序猜版本。\n读已交给作者的稿，沿用交付回执或查找结果中的 artifact_ref。\n已标明作者所指版本的稿件，直接按该引用读。别把手改前的原文当成这次底稿。\n选 selection 核对作者圈定的原字。看到邻文也不能扩大修改范围。\n选 sources 查交付时实际留下的取材和来路。历史记录不能替代现在的有效依据。\n选 result 只核这份交付后来怎样处理。不能凭对话结束或有稿件就说已入书。\n先看 summary、所读版本和实际覆盖范围。读到末尾不代表读全。只引用实际读到的内容。稿里写过、作者采用过、现在仍然有效要分别核实。",
    "parameters": {
      "type": "object",
      "properties": {
        "artifact_ref": {
          "type": "string",
          "enum": [
            "D4"
          ],
          "description": "选择一份已经交给作者的稿，沿用原件引用。本次可读交付（数据）[{\"value\":\"D4\",\"label\":\"《旧河》追加稿，已绑定作者 16:10 提交的手改及选段\"}]"
        },
        "view": {
          "type": "string",
          "enum": [
            "selection",
            "sources",
            "result"
          ],
          "description": "selection 读本次已提交的选段及允许查看的邻文。sources 查该稿交付时的取材、来源和缺口。result 核该稿的实际处置、所用版本和生效范围。"
        }
      },
      "additionalProperties": false,
      "required": [
        "artifact_ref"
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "artifact_ref": "D4",
  "view": "selection"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "read_delivery",
      "summary": "读到《旧河》追加稿的16:10 手改版。沿稿改写时保留未要求改动的手改。这里只是拟追加的部分。要核前文请另读原章，不要把两部分重复接入。作者圈定的是本次第一个文字段内的“船绳松了。”。只按 selected_text 核对选段，邻文供理解。本页已给出选段的全部内容。",
      "artifact_ref": "D4",
      "view": "selection",
      "material_kind": "delivery_original",
      "artifact_type": "prose_fragment",
      "title": "旧河",
      "mode": "append",
      "edit_source": {
        "label": "作者 16:10 提交的手改"
      },
      "decision_state": "pending",
      "segments": [
        {
          "ref": "t1",
          "kind": "text",
          "text": "她一回头。船绳松了。",
          "selected_text": "船绳松了。"
        }
      ]
    },
    "source_refs": [
      {
        "ref": "D4"
      }
    ],
    "versions": {},
    "coverage": {
      "scope": "本次选段及邻文",
      "reaches_end": true,
      "more": false
    },
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O3",
  "budget_after": null
}
```

</details>

<a id="tool-58"></a>

### T58　26 原样登记作者内容

[26 原样登记作者内容](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7740) · [原有场景](./2026-12-28-delivery-and-formal-work-tools.md#L2237)

本例条件　本条消息的信件，保留中间空行

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_verbatim_content",
    "description": "把作者明确指定要原样保留的文字，按指定用途交成一份原文稿。你选要求、去向和原文，应用照原字取出。这次只交稿。\n作者明确要把自己的文字原样用于作品时才用。只谈设想、确定创作方向或要求整理、润色、改写时不用。已有交付稿要采用或舍弃，沿那份原件办理。\n一次只交一件能独立决定的内容。先看要求里的范围、否定和条件，再选目标和原文。只选作品内容，别把委托、解释或你补写的文字带进去。未涉及的内容保留。\n有符合要求的片段就选 ref。连取几段时另选末段 end_ref，保留中间的原字、空行和换行。\n只取一小处时可用 quote，标点、引号和空格照原样。重句按返回的前后文选具体位置。\n按所列范围选正文去向。原位置不可用时先核对，不能改投其他章节。\n按 summary 核对交到哪里、实际取了什么、还有什么没办。已交稿不代表正式生效。只要看稿就停在交付。已有明确写入授权时核原件和实际处置回执，不重复询问。结果不明先回查。",
    "parameters": {
      "type": "object",
      "properties": {
        "request_ref": {
          "type": "string",
          "enum": [
            "R1"
          ],
          "description": "选作者本次明确要求原样保留的发言或其中一处。看清还要求先看稿还是正式采用。本次要求来源（数据）[{\"value\":\"R1\",\"label\":\"把下面的信原样接在第五章末尾，先给我看。\"}]"
        },
        "target": {
          "type": "string",
          "enum": [
            "T1"
          ],
          "description": "选本次要交的那一项，核对对象、位置和改变的范围。本次可选去向（数据）[{\"value\":\"T1\",\"label\":\"追加到第五章《归灯》末尾，默认另起一段\"}]"
        },
        "source_fields": {
          "type": "object",
          "properties": {
            "body": {
              "oneOf": [
                {
                  "type": "object",
                  "properties": {
                    "ref": {
                      "type": "string",
                      "enum": [
                        "P1",
                        "P2"
                      ],
                      "description": "选这处作者原文，连取时选起点。"
                    },
                    "end_ref": {
                      "type": "string",
                      "enum": [
                        "P2"
                      ],
                      "description": "只在连取时填同一发言中最后一段的引用，包含末段和中间分隔。"
                    }
                  },
                  "required": [
                    "ref"
                  ],
                  "additionalProperties": false,
                  "anyOf": [
                    {
                      "not": {
                        "required": [
                          "end_ref"
                        ]
                      }
                    },
                    {
                      "properties": {
                        "ref": {
                          "enum": [
                            "P1"
                          ]
                        }
                      }
                    }
                  ]
                },
                {
                  "type": "object",
                  "properties": {
                    "quote": {
                      "type": "string",
                      "minLength": 1,
                      "description": "填写一处能唯一定位的连续原字，不增删空格、标点或引号。"
                    }
                  },
                  "required": [
                    "quote"
                  ],
                  "additionalProperties": false
                }
              ],
              "description": "选择这一份要原样交出的正文。只追加时只选新增文字。"
            }
          },
          "required": [
            "body"
          ],
          "additionalProperties": false,
          "description": "只列要原样登记的内容。各项都从同一条作者发言取字，不提交改写后的文字。本次可用原文片段（数据）[{\"value\":\"P1\",\"label\":\"第 2 行原字“娘，我到渡口了。”（不含行尾分隔）\"},{\"value\":\"P2\",\"label\":\"第 4 行原字“灯替我留着。”（原文到此结束）\"}]",
          "minProperties": 1
        },
        "join": {
          "type": "string",
          "enum": [
            "paragraph",
            "inline"
          ],
          "description": "paragraph 另起一段，inline 紧接原句。没有特别要求时按已说明的接法，不重复加换行。"
        }
      },
      "required": [
        "request_ref",
        "target",
        "source_fields"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "request_ref": "R1",
  "target": "T1",
  "source_fields": {
    "body": {
      "ref": "P1",
      "end_ref": "P2"
    }
  }
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_verbatim_content",
      "summary": "已按作者原文交付信件原文稿，拟在第五章《归灯》末尾另起一段追加。本次没有写入正式作品。原文取自本次发言的第 2 至 4 行。原章其他内容保持原样。已交给作者查看，没有发起确认。无需为交稿再问一次。",
      "status": "delivered",
      "origin": "author_verbatim",
      "artifact_ref": "D1",
      "target": "T1",
      "selected": {
        "body": {
          "ref": "P1",
          "end_ref": "P2"
        }
      },
      "production_write_performed": false
    },
    "source_refs": [
      {
        "ref": "D1"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-59"></a>

### T59　27A 正式采用指定稿

[27A 正式采用指定稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L7954) · [原有场景](./2026-12-28-delivery-and-formal-work-tools.md#L3952)

本例条件　同一份交付有两个可指向的版本

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "accept_delivery",
    "description": "把作者已经明确决定采用的一份交付稿，按指定版本和这份稿原有的范围正式写入本书。\n先读完整委托和最新补充，核对作者是否要现在写入这一版的全部所示效果。只评价、讨论、试接、要求修改、仍有条件或所指不清时不用。选项可用不代表作者同意。\n一次选一份，核对稿名、版本、写到哪里和会改变什么。已有准确依据就直接办理。只缺稿件依据时先查证，确有歧义才问不清楚的那一点。不要重交原稿或让作者重复确认。\n要选版时再填 version_ref。只选作者明确指定的版本，不能用另一稿或后来的编辑代替。\n先看 summary 和实际回执，只报告已经生效的范围。已有结果不重办，结果不明先回查。原委托还有工作时，按实际生效的版本和最新要求继续。",
    "parameters": {
      "type": "object",
      "properties": {
        "artifact_ref": {
          "type": "string",
          "enum": [
            "D3"
          ],
          "description": "选择作者明确决定正式采用的那份交付。核对所指和实际写入范围。本次可选原件（数据）[{\"value\":\"D3\",\"label\":\"《归灯》第三稿，14:25 交付。替换第六章整章正文，需选版本。\"}]"
        },
        "version_ref": {
          "type": "string",
          "enum": [
            "V30",
            "V31"
          ],
          "description": "仅在所选原件要求选版时填写。选择属于该稿、符合这次决定的具体版本。本次可选版本（数据）[{\"value\":\"V30\",\"label\":\"D3 交付原文，14:25。\"},{\"value\":\"V31\",\"label\":\"D3 作者 14:42 提交的手改，父亲将信交给儿子。\"}]"
        }
      },
      "required": [
        "artifact_ref",
        "version_ref"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "artifact_ref": "D3",
  "version_ref": "V31"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "accept_delivery",
      "summary": "已按作者提交的14:42 手改版正式采用。已替换第六章《归灯》的正文。",
      "action_status": "adopted",
      "artifact_ref": "D3",
      "decision_ref": "J2",
      "duplicate": false,
      "production_write_performed": true,
      "effect": {
        "kind": "prose",
        "mode": "replace_scope",
        "chapter_seq": 6,
        "chapter_title": "归灯"
      },
      "version_ref": "V31"
    },
    "source_refs": [
      {
        "ref": "D3"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

</details>

<a id="tool-60"></a>

### T60　27B 舍弃指定未采用稿

[27B 舍弃指定未采用稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L8118) · [原有场景](./2026-12-28-delivery-and-formal-work-tools.md#L5057)

本例条件　只放弃独立交付的结尾修订稿

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "discard_delivery",
    "description": "舍弃作者明确放弃的一份未采用交付稿，结束这份稿的采用资格。保留原件、手改和历史，不改正式作品。\n读完整委托和最新补充，确定作者现在就要放弃这整份交付。只选另一稿、暂时不用、要求修改或只否定其中一处时不用。可选不代表作者同意。\n一次选一份。核对作者当时指的是哪一稿。已有准确依据就直接办。缺依据先查，仍有歧义只问不清楚的部分。不要追问理由或重复确认。\n先看 summary 和实际回执，逐份说明结果。已办不重做，结果不明先回查。不要自动补稿，也不要把仅在弃稿里发生的事写成前情。",
    "parameters": {
      "type": "object",
      "properties": {
        "artifact_ref": {
          "type": "string",
          "enum": [
            "D1"
          ],
          "description": "选择作者明确放弃的那一整份未采用交付稿。即使只有一份也要选。本次可选原件（数据）[{\"value\":\"D1\",\"label\":\"第六章《归灯》结尾修订稿 · 父亲拆信 · 只涉及末段\"}]"
        }
      },
      "required": [
        "artifact_ref"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "artifact_ref": "D1"
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "discard_delivery",
      "summary": "已舍弃《归灯》结尾修订稿。原件保留，正式作品未因此改动。",
      "action_status": "discarded",
      "artifact_ref": "D1",
      "decision_ref": "J1",
      "duplicate": false,
      "production_write_performed": false
    },
    "source_refs": [
      {
        "ref": "D1"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-61"></a>

### T61　写作修订 提交指定写作要求修订稿

[写作修订 提交指定写作要求修订稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L8283) · [原有场景](./2026-12-28-formal-material-maintenance.md#L338)

本例条件　作者只要看一版，新增允许坦白的情形

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_writing_rule_replacement",
    "description": "为作者拟一份修订稿，只改本书一条已生效的写作风格或创作约束。交稿不改变正式要求或正文。\n作者要修订现有条文时用。只讨论、试写、改眼前的正文、调整作者取舍或取消整条要求时不用。找不到原条先查，不另建一条顶替。\n一次选一条，核对原文和作者最新要求。只改说定的部分，写全修订后的条文。保留原类别、适用范围和未改的例外。已有准确依据就直接用，仍有歧义只问影响改法的那一点。\n改风格时写清怎样讲述。保留“尽量”“只在”等分寸，不把偏好改成硬性禁令。\n先看 summary。delivered 已交稿，reused 沿用原件，no_change 没有新改动。not_done 按原因补查或改正，unknown 先回查，不重交。发题不代表采用。只有正式采用回执才能说明新版生效。",
    "parameters": {
      "type": "object",
      "properties": {
        "replacement": {
          "type": "string",
          "enum": [
            "W1"
          ],
          "description": "选要修订的正式条目。只有一条也要选。不要填标题、稿件或取材引用。本次可选原条（数据）[{\"value\":\"W1\",\"label\":\"写作风格 · 重逢 · 尽量用称呼和动作表现关系变化\"}]"
        },
        "content": {
          "type": "string",
          "minLength": 1,
          "description": "写出修订后的完整要求。不要用修改命令、理由、差异说明或省略号代替全文。"
        },
        "used_materials": {
          "type": "array",
          "maxItems": 0,
          "description": "本次没有可选的额外材料，填 []。确需其他依据时先补查。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "当前只交稿，填 false，不传 after_answer。"
        }
      },
      "required": [
        "replacement",
        "content",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "replacement": "W1",
  "content": "写久别重逢时，尽量用称呼和动作表现关系变化。人物愿意亲口坦白时，保留那句直白的话。",
  "used_materials": [],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_writing_rule_replacement",
      "summary": "已交付风格要求《重逢》的修订稿。正式条文和正文未因此改变。未发确认题。",
      "status": "delivered",
      "replacement": "W1",
      "artifact_ref": "D11",
      "production_write_performed": false
    },
    "source_refs": [
      {
        "ref": "D11"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="tool-62"></a>

### T62　事实修订 提交指定关键剧情事实修订稿

[事实修订 提交指定关键剧情事实修订稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L8431) · [原有场景](./2026-12-28-formal-material-maintenance.md#L1449)

本例条件　同题两份证言，只收窄女客说法

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_plot_fact_replacement",
    "description": "给作者一份修订稿，只改本书一条已生效的关键剧情事实。交稿不改变正式记录、正文、人物所知或伏笔。\n作者要纠正、补准或重述同一件事、同一条证言时用。只查证、改正文、试写、另记后来的事或撤下整条时不用。找不到原条先查，不用新增顶替。\n一次选一条，核对原件和依据，写全改后的记录。保留说话人、条件、否定和未证实之处。说过不等于属实，答应不等于办完。原条不能自证新说法。别把计划、试稿或猜测当事实。依据不够先查。\n按事件、人物和出处辨认，别按同名、先后或最近读过的条目代选。\n要说正文已经写过，先核对相关原章。这一处没写，不代表后来没有发生。\n原条的出处已列在可选材料里。用到就选，不用重复查。\n一件一稿。多稿比较先交齐再请作者选择，要求一起生效时不要分开采用。\n先看 summary。delivered 已交稿，reused 沿用原件，no_change 没有新改动。not_done 按原因补查或改正，unknown 先回查，不重交。发题不代表采用。只有正式采用回执才能说明新版生效。",
    "parameters": {
      "type": "object",
      "properties": {
        "replacement": {
          "type": "string",
          "enum": [
            "F2",
            "F3"
          ],
          "description": "选要修订的那条正式剧情事实。只有一条也要选。不要填章号、稿件或材料引用。本次可选原条（数据）[{\"value\":\"F2\",\"label\":\"报秤人 · 女客的证言\"},{\"value\":\"F3\",\"label\":\"报秤人 · 掌柜的另一段证言\"}]"
        },
        "content": {
          "type": "string",
          "minLength": 1,
          "description": "写出改后完整的一件事或一条证言，保留未改细节，交代实际进展和必要限定。不要只写改法。"
        },
        "used_materials": {
          "type": "array",
          "items": {
            "type": "string",
            "enum": [
              "M3",
              "M5"
            ]
          },
          "uniqueItems": true,
          "minItems": 1,
          "description": "至少选一项实际支持修订的材料。只列真正用到的依据，不填原条或底稿。本次可选材料（数据）[{\"value\":\"M3\",\"label\":\"已核原段 · 女客说报秤的人姓韩\"},{\"value\":\"M5\",\"label\":\"已核原段 · 掌柜提到报秤人\"}]"
        },
        "request_confirmation": {
          "type": "boolean",
          "description": "只交稿填 false。确需作者现在决定这一稿且允许随稿提问时填 true。已有明确决定不重复问。"
        },
        "after_answer": {
          "type": "string",
          "enum": [
            "continue",
            "finish"
          ],
          "description": "答后还要核对、说明、改稿或续写选 continue。只等作者决定就完成委托才选 finish。"
        }
      },
      "required": [
        "replacement",
        "content",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false,
      "oneOf": [
        {
          "properties": {
            "request_confirmation": {
              "enum": [
                false
              ]
            }
          },
          "not": {
            "required": [
              "after_answer"
            ]
          }
        },
        {
          "properties": {
            "request_confirmation": {
              "enum": [
                true
              ]
            }
          },
          "required": [
            "after_answer"
          ]
        }
      ]
    }
  }
}
```

**调用参数示例**

```json
{
  "replacement": "F2",
  "content": "女客说报秤的人姓韩。她没有指明那人就是韩无忧。",
  "used_materials": [
    "M3"
  ],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_plot_fact_replacement",
      "summary": "已交付《报秤人·女客的证言》的修订稿。正式记录和原章未因此改变。未发确认题。掌柜的另一条证言未随本稿改变。",
      "status": "delivered",
      "replacement": "F2",
      "artifact_ref": "D12",
      "production_write_performed": false
    },
    "source_refs": [
      {
        "ref": "D12"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O2",
  "budget_after": null
}
```

</details>

<a id="tool-63"></a>

### T63　伏笔修订 提交指定伏笔与悬念修订稿

[伏笔修订 提交指定伏笔与悬念修订稿](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#L8594) · [原有场景](./2026-12-28-formal-material-maintenance.md#L2663)

本例条件　只改未写的安排，保留疑问

<details>
<summary>查看完整声明、参数、调用及相应回执</summary>

**当次原生工具声明**

```json
{
  "type": "function",
  "function": {
    "name": "propose_foreshadowing_replacement",
    "description": "为作者拟一份修订稿，只改本书一条已生效的伏笔或悬念，保住它要照应的问题或期待。\n作者要改这条线索、留白或回应设想时用。只查进展、讨论、试写、改正文、另设疑问、停止追踪或撤下条目时不用。找不到原条先查，不用新增顶替。\n一次选一条，写全改后的内容。分清正文已写、作者已定、仍未定和准备怎样写。说已铺垫或已回应要核原文。保留未改的揭示条件和有意留白，不硬编谜底或期限。\n先看 summary。delivered 已交稿，reused 沿用原件，no_change 没有新改动。not_done 按原因补查或改正，unknown 先回查，不重交。只有正式采用回执才能说明条目已更新。采用设计不等于正文已埋设或已回收。",
    "parameters": {
      "type": "object",
      "properties": {
        "replacement": {
          "type": "string",
          "enum": [
            "H1"
          ],
          "description": "选要修订的那条正式伏笔或悬念。只有一条也要选，不填标题、事实、稿件或材料引用。本次可选原条（数据）[{\"value\":\"H1\",\"label\":\"旧伞 · 原主是谁 · 木柄内侧留字的构想\"}]"
        },
        "content": {
          "type": "string",
          "minLength": 1,
          "description": "写清还要照应什么。已有铺垫与拟写内容分开说，保留关键细节、揭示条件和留白。不要只写改法。"
        },
        "used_materials": {
          "type": "array",
          "maxItems": 0,
          "description": "当前没有可选材料。未另取材的设想填 []。要依据正文或独立取舍时先补查。"
        },
        "request_confirmation": {
          "type": "boolean",
          "enum": [
            false
          ],
          "description": "当前只交稿，填 false，不传 after_answer。"
        }
      },
      "required": [
        "replacement",
        "content",
        "used_materials",
        "request_confirmation"
      ],
      "additionalProperties": false
    }
  }
}
```

**调用参数示例**

```json
{
  "replacement": "H1",
  "content": "旧伞原主是谁仍未定。拟将木柄内侧的留字改成两道深浅不同的刻痕，后文可让制伞人辨认。刻痕和辨认都还只是构想。",
  "used_materials": [],
  "request_confirmation": false
}
```

**对应工具结果正文**

```json
{
  "ok": true,
  "data": {
    "type": "observation",
    "status": "ok",
    "content": {
      "tool": "propose_foreshadowing_replacement",
      "summary": "已交付《旧伞的原主》的修订稿。正式条目和正文未因此改变，未登记回收。未发确认题。",
      "status": "delivered",
      "replacement": "H1",
      "artifact_ref": "D11",
      "production_write_performed": false
    },
    "source_refs": [
      {
        "ref": "D11"
      }
    ],
    "versions": {},
    "coverage": {},
    "omissions": []
  },
  "message": null,
  "error_code": null,
  "retryable": false,
  "observation_ref": "O1",
  "budget_after": null
}
```

</details>

<a id="common"></a>

## 七、还原场景所用的查阅声明

这只是本组示例的既知条件，不额外发给模型。模型收到完整的工具数组，不能从本页段落和标题选择工具。下列引用直接复用第五节相应时点的共同部分。已明确限制只读时不开放更改目标的位置操作。

<a id="samebase"></a>

### 同书查阅条件

样例假设本次能查作品、位置、原文、当前会话、人物、已有规则、剧情、伏笔、取舍和交付记录。只在相应引用已实际给到且仍有效时采用这些选项。P3、P6 指第三章与第六章，C1、C2 是许禾和许梨，At1、At2 是可核的故事时点，Read6 是第六章末。用来辨认原件的题名和时间均是假设数据，进入某章不代表故事事件已经发生。下列 17 项是为这些样例选择的共同查阅条件，不能预设为正式产品的必发数量。

以下各项使用对应条目的完整声明。

[read_work_plan](#tool-1) · [read_chapter](#tool-9) · [find_characters](#tool-11) · [read_character_profile](#tool-12) · [read_character_experiences](#tool-13) · [read_character_relationships](#tool-14) · [read_character_state](#tool-15) · [read_information_gap](#tool-16) · [read_world_rules](#tool-26) · [read_writing_rules](#tool-29) · [read_plot_facts](#tool-32) · [read_foreshadowing](#tool-33) · [read_author_decisions](#tool-46) · [search_deliveries](#tool-56)

下列项在本组有不同条件，使用下列声明。

```json
[
  {
    "type": "function",
    "function": {
      "name": "read_structure",
      "description": "查本书的实际目录、章节顺序、空位、相邻章节和写作进度。需要核对本次准备写在哪里时，也可以核对具体章或拟建位置。\n作者问写到了哪里、某章前后是什么、哪里还没有正文，或需要跳写、补写、调整目录时使用。章号已经明确且只想读正文时直接读章。普通顺写新章可以随稿定位，无须先查完整目录。\n看章节顺序和前后关系用 chapters，看卷、章、场的挂接与空位用 structure，只要数量用 stats。核位只需指明准备写在哪里。按全书章号、已有章位或相邻关系选择，不用提供卷名、章名或场名。只查资料时不要选位。只有明确选定或切换本次拟写位置时才提供 for_operation。取材章不会自动变成拟写章。\nfacts 是本次实际读到的目录或统计资料。空章位、已有空章和已有正文是三种情况。有正文不代表这一章已经完成。children_known=false 表示下级位置尚不明确，chapter_seq_complete=false 时不能推算全书章号。只有收到 creation_target 才能说本次核定了拟写位置。选位不会建章、交稿或改正文。未核定时看位置、底稿或相邻关系的实际问题，无需补题名。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。\n本次可浏览目录、位置和统计，不切换拟写目标。",
      "parameters": {
        "type": "object",
        "additionalProperties": false,
        "properties": {
          "facet": {
            "type": "string",
            "enum": [
              "chapters",
              "structure",
              "stats"
            ],
            "description": "chapters 查章节进度和相邻位置，structure 查实际对象与位置关系，stats 查作品统计。每次选一类。"
          },
          "target_ref": {
            "type": "string",
            "enum": [
              "P6"
            ],
            "description": "查具体章或章位时选本次提供的章或章位引用。查结构时选真实对象或位置引用。查统计不用填。 本次可选（数据）{\"P6\":\"第一卷第六章《空袋》\"}"
          }
        },
        "required": [
          "facet"
        ],
        "oneOf": [
          {
            "properties": {
              "facet": {
                "enum": [
                  "chapters",
                  "structure"
                ]
              }
            }
          },
          {
            "properties": {
              "facet": {
                "enum": [
                  "stats"
                ]
              }
            },
            "maxProperties": 1
          }
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "search_prose",
      "description": "按原文中可能出现的词句，在本书正式正文中找相关章节和上下文片段。适合回查称呼、对白、物件、地点或线索出现在哪里。\n不知道具体在哪章，或要比较多处出现时使用。已知章节且需要读清前后因果时直接读章。找作者说过的话查会话原文，找未入书稿件查交付原件。\n先选最有辨识度的原文用词。只关心某一卷或一段章节时再限定范围。查不到可以换称呼、别名或原句的一部分。需要更多命中时按返回的续查标记继续。要判断谁说了什么、事情如何发生或怎样修改，按命中位置读相关原章。\nhits 是这页命中的章节，hit_count 按章计。snippet 用来定位，literal_match_count 只说明字面出现次数。同名未必是同一个人。若有带原文范围的精确摘录，只能据此说明该范围。检索不能代替完整读章或取得修订资格。coverage.more_chapters=true 表示还有命中章。零命中只说明这个范围里没有搜到这组用词。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。",
      "parameters": {
        "type": "object",
        "properties": {
          "query": {
            "type": "string",
            "minLength": 1,
            "description": "输入要找的实际词句。一次查一个明确线索。"
          },
          "limit": {
            "type": "integer",
            "minimum": 1,
            "description": "本页最多返回多少个命中章，按章计数。",
            "maximum": 10,
            "default": 5
          },
          "volume_ref": {
            "type": "string",
            "enum": [
              "V1"
            ],
            "description": "只查指定卷时，选本次提供的真实卷引用。省略所有范围字段时查本书。 本次可选（数据）{\"V1\":\"第一卷《末班船》\"}"
          },
          "from_chapter_seq": {
            "type": "integer",
            "minimum": 1,
            "description": "只查这一段全书章节，包含首尾。起章不能晚于止章。不要同时指定卷。"
          },
          "to_chapter_seq": {
            "type": "integer",
            "minimum": 1,
            "description": "只查这一段全书章节，包含首尾。起章不能晚于止章。不要同时指定卷。"
          }
        },
        "additionalProperties": false,
        "oneOf": [
          {
            "required": [
              "query"
            ],
            "not": {
              "required": [
                "cursor"
              ]
            },
            "dependencies": {
              "from_chapter_seq": [
                "to_chapter_seq"
              ],
              "to_chapter_seq": [
                "from_chapter_seq"
              ]
            },
            "allOf": [
              {
                "not": {
                  "required": [
                    "from_chapter_seq",
                    "volume_ref"
                  ]
                }
              },
              {
                "not": {
                  "required": [
                    "to_chapter_seq",
                    "volume_ref"
                  ]
                }
              }
            ]
          }
        ]
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "session_message_read",
      "description": "在当前会话中找回作者原话、先前讨论、曾经的工具调用和实际回执。可以按词句找记录，也可以直接读一条已知记录。\n需要核对原话、条件、否定、先前操作，或较早消息已经被整理且当前材料不足时使用。已有完整来源就直接使用。查本书当前有效的取舍、其他会话的交付原件或正式正文时，分别查作者决定、交付记录或原章。\n不知道消息在哪里时，用记得的原词查找。拿到坐标后，用同一条记录的 run_id 和 run_sequence 直接读取。已知坐标不用再搜。核对说话人、原话和上下文，分清作者的决定、主创的建议和工具实际执行的结果。遇到整理目录时，沿对应的 locator 读取原消息。\nmatches 给出命中的角色、位置和片段。要核实原话就读对应记录的 entries。record 是记录信息，block 是原始内容块，covered_source 只指向被整理的消息。长内容按同一记录和版本的分片顺序读全。旧回答、摘要或目录不能代替作者原话。历史里曾经同意过，也不能直接授权本次操作。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。",
      "parameters": {
        "type": "object",
        "properties": {
          "query": {
            "type": "string",
            "minLength": 1,
            "description": "按当前会话原话中的字词查找。不能同时给出消息坐标。"
          }
        },
        "required": [
          "query"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

<a id="altbase"></a>

### 换书后的查阅条件

15b 独立假设当前只开放本次五个查阅入口，尚未绑定新书的人物、章、卷、时间、旧稿或处置。条件用于展示跨书隔离，不表示正式产品对新书固定只开放五项。

以下各项使用对应条目的完整声明。

[find_characters](#tool-11) · [read_author_decisions](#tool-46) · [search_deliveries](#tool-56)

下列项在本组有不同条件，使用下列声明。

```json
[
  {
    "type": "function",
    "function": {
      "name": "session_message_read",
      "description": "在当前会话中找回作者原话、先前讨论、曾经的工具调用和实际回执。可以按词句找记录，也可以直接读一条已知记录。\n需要核对原话、条件、否定、先前操作，或较早消息已经被整理且当前材料不足时使用。已有完整来源就直接使用。查本书当前有效的取舍、其他会话的交付原件或正式正文时，分别查作者决定、交付记录或原章。\n不知道消息在哪里时，用记得的原词查找。拿到坐标后，用同一条记录的 run_id 和 run_sequence 直接读取。已知坐标不用再搜。核对说话人、原话和上下文，分清作者的决定、主创的建议和工具实际执行的结果。遇到整理目录时，沿对应的 locator 读取原消息。\nmatches 给出命中的角色、位置和片段。要核实原话就读对应记录的 entries。record 是记录信息，block 是原始内容块，covered_source 只指向被整理的消息。长内容按同一记录和版本的分片顺序读全。旧回答、摘要或目录不能代替作者原话。历史里曾经同意过，也不能直接授权本次操作。\n只查当前作品，回查对话只限当前会话。按实际来源、版本和覆盖范围说明你查到了什么。局部没找到不能推断全书或整段历史都没有。要接着读时，向原工具只传 cursor，值取上页返回的 next_cursor。换目标或条件要重新查询。来源变更就重新查证，读不到时说清缺口。查阅本身不授权修改或正式写入。",
      "parameters": {
        "type": "object",
        "properties": {
          "query": {
            "type": "string",
            "minLength": 1,
            "description": "按当前会话原话中的字词查找。不能同时给出消息坐标。"
          }
        },
        "required": [
          "query"
        ],
        "additionalProperties": false
      }
    }
  },
  {
    "type": "function",
    "function": {
      "name": "read_work_plan",
      "description": "查阅本书当前已保存的作品概况和正式叙事规划。用它核实这本书要写什么、已有大纲怎样安排，以及某卷、某章或某场原来准备怎样写。\n当前材料缺少所需的正式规划，或你需要核实它是否仍然有效时使用。已有完整且有效的内容就直接用。查已经发生的剧情要读正式正文，查作者尚未定稿的方案要读交付原件。\n每次查一个对象。知道要查什么就直接读取。找不到具体规划时先查规划索引，再按返回的对象读取。内容不完整时沿续读标记接着读。目录位置、计划和正式正文分别理解。\ncomplete 表示本次目标已读全。读全索引只说明看到了全部入口。partial 表示只读了一部分，按 next_cursor 续读。absent 表示已核实该目标尚无正式内容。读不到或版本已变时按回执重新定位，不能当成没有。规划里写过的情节仍须核对正文是否已经发生。\n先看本次结果和实际对象。not_done 表示未办成，按回执指出的原因和下一步补读、改正或停止。unknown 表示尚不能确定结果，先核实原记录，不重复提交。缺少依据不能假装已经读取，旧版本失效不能换个对象继续。",
      "parameters": {
        "type": "object",
        "properties": {
          "target": {
            "type": "string",
            "enum": [
              "profile",
              "book",
              "index"
            ],
            "description": "profile 查作品定位和简介，book 查正式全书大纲，index 查有哪些规划。查具体卷、章、场景或节点时，选本次提供的规划引用。"
          }
        },
        "required": [
          "target"
        ],
        "additionalProperties": false
      }
    }
  }
]
```

<a id="proof"></a>

## 八、实施落点及检查

- [AU11](../../../tasks/slices/AU11-creative-partner-conversational-voice.md#authoring-tool-handoffs)与 [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#chapter100-g1-checkpoint)先核 04–10、12，确认读甲、查第三章后仍能对乙手改版改指定处，答后取得合法范围，查证与正式办理分开。沿原章和同稿比较实际交付，核是否需要作者重新贴稿、重选或返工。
- [B42](../../../tasks/slices/B42-model-behavior-evidence-tier.md#instruction-consumption)和 [B71](../../../tasks/slices/B71-provider-message-fidelity.md#instruction-wire)按每次实际请求分别核声明、参数组合、原话、真实调用、配对回执与后继供给。参数省略、越界、旧选项、未办和结果未知分别举证。对后台核指定材料和唯一提交形状，不借前台工具。
- [B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit.md#seven-tool-comparison)核正确入口能否被发现、原件能否对应及最后是否真的改对。沿 [B56](../../../tasks/slices/B56-quality-maintenance-gates.md#pre-delivery-self-review)与 [B105](../../../tasks/slices/B105-authoring-hooks.md#hook-start)核实际待交版、检查结果、写入变化和旧资格退出。后台完成和交稿回执不能代替这些事实。
- 本页确认发送分工和原文组合。JSON 形状与参数实例检查不证明作品、授权、原件或事务真实成立。没有新发模型请求或执行真实写入。实际工具接入、不同协议、同名异书、真实手改与界面效果仍须沿原任务通过真实 Tauri 工作台核验。

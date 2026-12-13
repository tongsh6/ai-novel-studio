# VS-00G 承重事实完备性与补全回路 contract pack

> 状态：**Frozen**（2026-07-22 用户拍板 OQ2/OQ4/OQ6/OQ7，其余取建议默认；§8 记裁决）
>
> 授权来源：M3 节拍狗粮审计三病灶（收官循环/地基事实真空/创作锚在场但无效，
> `tasks/NEXT.md` 2026-07-22 审计节；证据 `artifacts/novel-output/p1-100k-dogfood/m3-audit-2026-07-22.txt`）
> + `notes/2026-07-22-prompt-as-function-of-state.md`（方向定型与两项用户拍板：工作假定层全要素
> 开放、盘点触发 A+B+C）+ `08` §10 未冻结项与 §8 序位 4/6 的"随创作动作提出时冻结"授权。
>
> 三条基准纪律适用：场景化验收红线（AGENTS.md）；地板档 forcing function；
> **狗粮 runner 不是用户画像**——本包每个对象附「真实作者问句」，百章标本只做验证靶不做参数来源。

---

## 统一主 Agent 下的盘点路径

2026-12-09 前向设计，达成度见对应任务。作者从对话提出整理需求，主 Agent 按作品读已有正文、摘要和档案，报告已查范围。能绑定原文的提炼才可作为有出处的候选。推断和暂用内容保留标识、依据和作者否决权。人物、设定和全书规划建议分别进入对应现有提案工具，作者通过同一采纳事务决定哪些成为作品事实。下一次请求以实际裁决和仍有效的材料为准。原 §8 的作者选择仍须逐项核对，旧盘点角色、固定全量输入、定时催办按 ADR-0037 退出当前实施路线。[愿景 §2.4](../00-vision-and-engineering-roadmap.md#24-创作信息获取元原则最小供给按需求证证据闭环2026-10-27-用户拍板) · [任务与判据](../../../tasks/slices/VS-00G-fact-inventory-run.md#从书稿整理设定)

**2026-12-11 当前来源边界补充（前向设计）**：作者明确提出主动设定人物、风俗文化以及未来资料搜索需求。正文盘点只是一种正常创作行为，不是建立档案的前置条件；作者主动给定、共同设计、从作品原文提炼及参考外部资料，均使用同一创作伙伴及现有档案、采纳、后继获取链。已确认设定可以早于正文存在；阅读参考资料不是自动采纳，参考资料可直接辅助正文或参与构思。通用材料身份、版本、真实依据与扩展职责只归 [VS-00C 创作材料来源收敛](VS-00C-creative-context-assembly-contract-pack.md)，作者原文保真与正式裁决继续走现有 owner。本包只承接从书稿提炼与作者主动设计等实际创作场景，不再创建独立来源模型、盘点入口、知识库或工作流程。首次真实《雾渡》已见未读原文即提案、混入被舍弃草稿，故有据提炼须具备作者可复核的实际材料依据，不能把普通生成来源或模型自报引文当原文证据。模型语义理解与事实正确性的文学判断不由绑定机制代签。当前实施范围与正反例见本任务；未来外部资料能力不在此批提前开发。

#### 人物小传随创作形成

**2026-12-13 作者确认方向，待实施。** 沿 [VS-04 的信息吸收和待办退出](VS-04-adoption-boundary-contract-pack.md#随创作吸收信息与结束待办)，作者可以先写小说。即使从未单独创建小传，人物页也应逐渐形成可查、可纠正、后续创作能实际使用的小传。“不自动改小传”的范围限于保护作者亲写或已经选定的文字。系统可自行整理和更新有依据的内容，不能覆盖作者原文或擅自增加文学设定。

- **作者已定和书中已写。** 按人物、时点和适用范围整理。保留原话、出处和说话人。角色说过什么可以直接记录，其说法是否属实另看证据。作者后来明确纠正的内容优先于旧提案，既有正文有出入时保留原文供核对。
- **从书稿归纳。** 模型结合已读范围内的叙事视角、行动和情节推进判断人物作用。足以判断时可自动标为主角，直接用于理解当前作品，允许作者改正。只说明目前写出的格局，不预定后文主角、视角或结局。依据尚弱时保留为读法或假定，不按名字出现次数、篇章阈值或提案票数定性。
- **尚未决定。** 人物动机、谜底和未来走向可以一直留白。整理不填空，不强迫作者逐条排除旧猜想。只有作者想选一种写法，或眼前创作确实需要取舍时，才把具体差异带回对话或待选方案。

同一人沿用人物编号。没有小传也要能从可核实的原话或书稿辨认对象，不能按同名把旧稿直接挂到某人。作者说定的内容随决定生效，需要理解正文的部分随续写、审读或主动补查按需整理。打开档案只读已有结果，未查部分说明范围，不因每章采纳额外调用模型。换会话时仍可按需查到当前依据，不把系统归纳伪装成作者原话或独立证据。

**按需整理的触发（队列设计，待实施）。** [作品变化任务队列](../domain/25-maintenance-hooks.md#作品变化任务队列)可在空闲时合并处理尚未核对的范围。前台续写或主动补查已经获得有效结果时，按同一来源和版本复用，剩余范围仍可继续。排队期间作者新作的决定立即按原路径生效，模型不得把待核的旧整理当作最新依据。

本节明确日常整理与下文正式盘点的分工。显式盘点仍支持档案提案、全书规划建议和工作假定。逐项采纳留给确需选择的方案。已有依据的整理直接可用，尚无依据的临时假定仍按原规则处理。作品没有手工登记的主角小传，本身不足以要求作者补办。

#### 对话定下人物设定

2026-12-13，见 [ADR-0040](../adr/ADR-0040-character-passages-and-drafts.md#contract-影响)。作者说“沈砚十六岁离家，三十四岁回来。他寄过信”。模型分别选择作者原话，判断第二句指谁。应用核对作者提交和所选区间，按项记住。改口时从本书当前 `read_archive(decisions)` 选择那条决定，原有人物编号随决定保留。年龄可改，寄信的取舍独立有效。模型没有明确把握时留在讨论中，不按名字猜目标。

工作台 `get_characters` 返回本书编号、正式小传和按人物编号归集的有效设定摘要。名单按编号汇集两类来源，同名分别列出。姓名搜索不开放混合修改，选人后按 `get_work_decisions(target, page)` 查该编号的取舍。没有确认所指的字样只能帮助查阅。原话、调整和撤销仍由原决定提供。

工作台与模型概况按独立人物编号计数，已有小传与有关联的作者设定只计一次。`read_archive(characters)` 也能找到还没有小传的人，带姓名、人物编号、设定数与 `profile_state: unwritten`。该行可用来选择所指，不带小传材料版本。按人物查 `decisions` 取得可用原话与版本。给已有身份第一次拟小传时，`propose_character.profile_for` 必须选实际采用的决定所指的人物编号，`used_materials` 声明依据。另创新人和修订已有小传仍有各自的入口。采纳沿原编号写入小传，同一人的其他初稿改为重议。已采用的决定变化后重新核对原稿，姓名相同不影响其他人物。

#### 人物选段的来源与效力

2026-12-13，实际需求见 [VS-00G 沈砚的四份稿](../../../tasks/slices/VS-00G-fact-inventory-run.md#没有小传也能查人)。在同一主 Agent 需要整理时，允许模型从本次真正收到的当前正文段中选择人名和言行。应用从所选段复制原文，核姓名字样、来源和版本。沿已有、逐次追加的会话工具结果读取成功选段，按作品查阅，跨会话可用。没有成功提交的整理不能显示。重复提交同一处不增加条目。

只对所选原句负责。展示时将“AI 整理”与原文、小传、未采纳人物稿和作者取舍分开。按字样聚合方便回查，不证明身份相同，不记为整章已整理。旧章变化后重新核对片段，失去有效出处时收起，其他来源与正式档案保留。创作伙伴可按需查阅有依据的选段，真正用作稿件依据仍需读原文。作者明确归属、纠正与撤销仍按 B48 单独核对。不得把人物选段作为补全、覆盖或归并正式档案的授权。

### 全书规划在现有概况中的交付（2026-12-13）

“全书怎么写”可以只讨论叙事，也可以提出大纲。只有作者需要决定预计卷数、连载形态或目标篇幅时，才使用现有 `work_profile` 候选。模型选择工具和建议内容，应用提供与核验可写字段、真实来源和裁决，不识别自然语言关键词，不将普通讨论自动转成提案。正式盘点仍按 §8 分别核对三类交付，不从模型说过“已提交”推定作者已有可执行方案。

沿 `propose_work_profile` 提交 `planned_volumes`、`serial_form`、`target_length` 中有依据的部分，可与其他概况字段共同构成一次明确裁决。两项数量为正整数，连载形态是作者可读的文字。作者原句登记保留实际选段，数字只认完整十进制原文，中文数量的语义转换由模型另拟待审方案。未提及字段保持原值。应用不设默认篇幅、收官条件或自动扩写要求，愿景 §2.5 优先于下文早期收官策略。

沿现有请求准备时的正式事实版本仅核概况域，覆盖书名和规划，不用更新时间、浏览、其他域变化作依据。缺少依据或概况已变时保留旧稿，可重新讨论，不用旧候选覆盖作者的新决定。采纳后由同一作品档案提供给概览与 `read_archive(profile)`，沿既有材料版本资格和历史失效规则消费。概况仅在有实际规划时计入对应事实，空规划不改变原有概况材料版本。大纲、正文、工作假定不因规划提案而产生或转正。

## 1. 范围与真实作者问句

| 对象 | 真实作者问句（答不出即砍） |
|---|---|
| 承重事实清单 | 作者说"写下一章"时，系统怎么知道这次写作缺了什么关键设定、缺了该怎么办？ |
| 缺席守则 | 作者还没建主角档案就开写（完全正常的起步方式），AI 凭什么不乱立主角？ |
| 设计负债规则 | 作者写了几十章沉浸在剧情里，谁提醒他"你的主角团还没登记、书还没有骨架"？ |
| 设定盘点 | 作者自由写作/接手旧稿后想把设定整理成档案，谁替他从正文里捞出来？ |
| 工作假定 | 作者没空整理档案但还想继续写，AI 的合理猜测怎么既生效又不冒充事实？ |
| 全书骨架 | 网文作者本来就有"这书写多长、怎么连载"的意图，产品哪里让他说、说了怎么起效？ |

非目标：卷级蓝图完整对象化（E14-E17，NEM-GAP-07——本包只落全书骨架消费面；**卷级蓝图已由
`VS-00J` 独立冻结，2026-10-22，不再归本包**）；存量书稿导入（全库零先例，独立能力另立，见 OQ7）；
prompt 体系化静态维（目录/骨架/口径库，归 `UA01-agentic-loop-prompt-hardening`）。

---

## 2. 对象

### 2.1 承重事实清单（CapabilityFactManifest）

每个创作能力声明其承重事实（08 要素模型在执行层的投影视图；NEM-GAP 表是文档级静态负债，
manifest 是运行时逐作品动态判定——两账切分）：

| 能力 | required（缺失须处置） | recommended（缺失记录） |
|---|---|---|
| prose_writing | 视角/主角（narrative_role=PROTAGONIST 或暂用态主角）、目标章设计（E18-E22） | 出场阵容、卷弧目标、题材锚（E03）、全书骨架 |
| plot_outline | 全书骨架、题材锚、主角 | 阵容、最近摘要窗、五脉摘要 |
| character_design | 现有阵容 | 主线冲突、题材锚 |
| world_building | 题材锚、premise | 既有规则集 |

- 每项事实声明：`element_ref`（08 要素编号）、`presence_query`（机械查询口径）、
  `on_absent`（缺席守则 ref 或 MissingPolicyResult 档位）、`on_unbuilt`（负债规则 ref）。
- **判定机制不另立**：完备性判定作为 `MissingPolicyResult`（VS-00C §3.0.3）的类别扩展
  （新增 `design_missing` 缺失类别），沿用其四档严重度与"provider 调用前系统判断"的时序
  （VS00C-I9 统一决策不变量继续成立）。挂载=判断纪元机械准备步（ADR-0025 "机械准备
  判据：输出对相同输入恒定、不含创作判断"——manifest 对照查询恒定，合格）。

### 2.2 缺席守则（AbsenceDirective）

承重事实缺席时注入的**正向文本**（缺席声明+行为守则），与 OmissionNote（记录"没带什么"）
互补而非替代。例（主角缺席）：

> 本作品尚未确立主角档案：延续既有视角人物写作，不得另立新主角、不得让新角色接管主线。

真空变体（D1，2026-08-25）：角色档案**显式为空**（roster: []）时上述守则是死锁令
（无名可用又禁止取名），换 `protagonist_missing_vacuum`：

> 本作品尚无任何角色档案：请为出场人物取用稳定的具体名字并全文保持一致，不得用「主角」
> 「反派」这类叙事标签指称人物；人物档案将在写作后提请作者确认。

MBC 判例：为旧模型失败模式（gpt-oss 凭空造角）建的防线把守指令的 qwen3.8 逼进镜像失败
（正文写「主角」，M3 标本 166 章 0 处 vs M5 41 处）——**换模型族后防线须复验**。
快照缺 roster 数据源时维持原守则（无法确认≠确认为空）。

- 守则文案为**预定义模板**（机械域内，不问模型；ADR-0025 边界注记：模型现场生成守则即出
  机械域，禁止）；归"系统口径文案"层（ui47 §2.3 第 3 层）+ 模型口径库（UA01 架构层落地前
  暂放各注入点常量，登记迁移）。
- 与 06 §5.0 `absent`（"必须明示缺失"）语义一致，是其守则化升级；写入 06 §5.0 修订（§10）。

### 2.3 工作假定（既有对象的"暂用"态，非新实体）【已拍板：全要素开放】

**设计原则（2026-07-23 用户拍板"慎重新增实体"）**：工作假定不是新对象/新注册表，
而是**既有结构化实体的 `tentative` 态 + 来源标注 + 暂用标记**。既有实体本就带
AdoptionStatus 状态机（tentative→accepted/discarded）与多维字段，消费侧现在只是
硬过滤 tentative（如 `WorkArchiveRepo.characters` 只读 accepted）——假定=复用其
tentative 态并为其开一条"可标注注入"读取通道。**新增实体数=0**。

承载映射（按要素落到既有实体，非新建）：

| 假定的要素 | 承载实体 | 形态 |
|---|---|---|
| 主角/视角、阵容 | `Character` | `status=tentative` + `narrative_role` + 来源=ai_assumption |
| 目标体量/连载形态/创作锚 | `works` | 字段值 + `status=tentative`（works.status 本默认 tentative） |
| 世界规则/伏笔/风格（记忆类） | 见下"记忆类特殊处理" | — |

- **两处最小改动**（不动存储结构，除来源标注字段）：
  1. **来源/暂用标注**：既有实体加 `provisional_source`（如 `ai_assumption`，区分"AI 假定"
     vs"作者候选"）与 `provisional_active`（是否正在注入）——加字段而非加表（阶梯第 2 步）；
  2. **可标注注入通道**：消费侧从"硬过滤 tentative"改为"可注入 tentative 但带【暂定】标注"
     ——改一处读取逻辑（阶梯第 3 步），存储不动。
- **生命周期=既有 AdoptionStatus 状态机，不新建第三套**：
  `tentative（provisional_active）→ 作者确认 = accepted（就地转正，连"产新 TENTATIVE 提案"
  都省）｜作者否决 = discarded`。转正落在 ADR-0019 INV-1 内（canon 只从 tentative 进入）。
- **三防护（逐条硬性，语义不变）**：①显式标注——注入文本【暂定】前缀+依据，模型与作者
  双侧可见；②作者一键确认（就地 accepted）/否决（discarded）；③寿命追踪——
  provisional_active 超 N 章未决出负债 finding 催办（N=10，OQ3）。
- **一致性**：同批假定机械校验互不矛盾（盘点产出时）；与既有 accepted canon 冲突的假定
  不得置 provisional_active（canon 优先）。
- **假定 vs 盘点候选=同一 tentative 对象的两种意向**（先例排查后的收敛）：盘点候选=
  tentative 且 `provisional_active=false`（等采纳，不注入写作）；工作假定=tentative 且
  `provisional_active=true`（未采纳但已注入，带【暂定】）。二者不是两类实体，是一个
  tentative 对象的一个布尔位。
- **记忆类特殊处理（AU-09 红线保留）**：世界规则/伏笔/风格属记忆类，AU-09"未采纳候选不写
  记忆"红线对 memory_items 有效——记忆类假定**不写 memory_items**，其暂用值以**注入层
  临时材料**形态存在（缺席守则的富化变体：带【暂定】的一段文本，随注入产生随 turn 消失，
  不落持久层），确认时才走 seed 采纳落 memory。即：Character/works 类假定=持久对象 tentative
  态；记忆类假定=注入期临时文本。两类都不新建实体。
- **语义切分（先例排查三处同词冲突，保留）**：
  - 与 `CreativeOutputSelfReport.assumptions`（VS-00C §3.0.4 写后自报告）同名不同物：
    自报告可作候选来源，不自动成为暂用态；
  - 与 06 §5.5 `requires_confirmation`（未确认材料不纳入）切分：暂用态是显式标注的系统
    判断非普通材料，本包为其开可标注注入通道（突破授权=2026-07-22 用户拍板）；
  - 与 AU-09 红线：见上"记忆类特殊处理"。

### 2.4 全书骨架（WorkSkeleton）

works 表第二批创作向字段（CA01 先例全链复制：migration+cast+normalize_attrs 白名单+
profile/work_snapshot 投影+判断 call1 nil 过滤+探索面 profile 渲染——CA01 CP1 记录为
接入点清单 SSOT）。字段名沿用 `34` §4.1 既有设计清单（唯一先例）：

- `target_length`（目标字数；产品判据对齐 milestones §3 阶梯）
- `planned_volumes`（预计卷数）
- `serial_form`（连载形态：连载/买断/短篇集等，自由文本+建议值）

消费（CA01"在场但无效"判例的直接修正——**字段在场≠守则生效，必须做成规则+决策点邻近注入**）：
- 规划期强制注入：全书骨架段+当前进度位置（"当前 N/M 章，全书 P%"）+
  **收官守则**（预定义指令式文案："距目标体量尚远，本批不得规划终局/收官章；收官只允许
  在作者明示或达到目标体量后"）——位置=规划 prompt 决策点邻近（六段骨架⑤位）；
- 负债规则消费（§3.2 R6/R7）；
- 探索面 profile 面三行（同步律同批）。

---

## 3. 机制

### 3.1 完备性判定（机械准备步扩展）

```
能力执行前（机械，0 调用）：
  manifest[capability] 逐项 presence_query
    → 在场：常规注入（VS-00C 分层+预算不变）
    → 缺席且有守则：注入 AbsenceDirective（预定义文案）
    → 缺席且 required 达 block 档：MissingPolicyResult 现有 block/confirm 通道
    → 该建未建（对象类事实从未物化）：记 design_missing（进 trace；负债规则消费）
  暂用态对象（provisional_active）：以【暂定】标注注入对应事实槽位
```

### 3.2 设计负债规则族（三态对账扩展：对照"应有设计态 vs 设计态缺位"）

沿用 VS-00F §3 规则框架与 finding 结构（rule/ledger/severity/signal/source_refs/
proposed_disposition），编号续接（R2 收编落地）：

| 规则 | 判定（确定性，I-L4） | 处置方向 |
|---|---|---|
| R2 无设计接管（收编） | 近窗高频出场人物 ∉ roster（依据=章摘要人物栏统计） | 引导物化（盘点该人物）或 revise_prose |
| R5 主角未物化 | 已写章数 ≥ 阈值 且 无 accepted narrative_role=PROTAGONIST 且无暂用态主角 | 引导物化（盘点/立项流） |
| R6 骨架缺位 | 已写章数 ≥ 阈值 且 target_length 空 | 引导补立项（对话流确认目标体量） |
| R7 提前收官 | 进度 < 阈值% 且 近窗章计划含终局/收官功能定位密度异常 | revise_design（调整规划）或作者确认收束 |
| R8 假定寿命催办 | 激活工作假定存续 ≥ 寿命阈值章 且 仍未经作者确认/否决 | revise_design（确认或否决该暂定设定） |

R7/R8 落地口径（CP6 冻结）：

- R7 判定三件同时成立：`target_length` 已设且 > 0（缺位时整体让位 R6，两规则不重复报同一
  缺口）；进度 = 已采纳正文字数 ÷ target_length × 100 **< 70**；末 **5** 章（按 seq）中有章
  的 `title` 或 `plan_direction.chapter_role` 命中强标记 `终局/大结局/完结/收官/落幕`。
- R7 是**规划位置异常**，不是题材漂移（后者归 VS-00F R3 题材承诺）；signal 同时给出进度
  百分比与命中章号，作者据此判断是"规划要改"还是"真要收束"。
- 两阈值（70% / 5 章窗）与寿命阈值同走 I-L4 策略化路径，不从狗粮书标定。

- **I-L1 措辞修订**（§10）："引用真实存在的对象"扩为"引用真实存在的对象**或真实执行的
  缺位查询**（负债 finding 的 source_refs=证据侧：统计窗口章/摘要 refs/空查询口径）"。
- 阈值全部策略化（不从狗粮书标定；默认值来源=milestones 产品判据推导或 Experience 回路，
  I-L4 阈值调整路径不变）。
- 处置四枚举复用；`引导物化` 落为 revise_design 的引导变体（处置动作携带盘点入口），
  不新增第五处置（OQ5 确认）。

### 3.3 设定盘点（fact_inventory run）【已拍板触发 A+B+C】

- 运行形态：`fact_inventory_v1` AgentRun profile，照抄 `ledger_reconciliation_v1` 壳
  （readonly 纪律+模型只起草计划；区别：**提炼环节是创作判断，模型参与**——盘点=模型读
  现状材料提炼设定提案，机械环节负责材料装配与提案集校验）。产出恰一个 tentative
  **设定提案集**。
- 提案集内容=**既有 seed artifact 家族**（06 §4.5.2 映射零新增）：`character_seed`（含
  narrative_role 建议）/`world_rule_seed`/`foreshadowing_seed`/`style_rule_seed`/
  `constraint_seed`；另可含全书骨架字段建议与工作假定候选（见 OQ4）。
- 逐项采纳：复用 `TentativeArtifactSet.adoptable_units`，`per_candidate_type?` 白名单从
  character_seed 扩到全 seed 家族（收编 user-journeys H13"伏笔/规则逐项采纳扩展"登记）。
- 交互：45§2 引导流（候选+确认收束）与 §4.3"读文本→提取→确认卡"先例；提炼先例=
  ChapterSummaryGenerator（失败容忍+独立 prompt+采纳边界）。
- 触发：A=负债 finding 处置动作（`protagonist_undermaterialized` 卡显示「发起盘点」，
  携 `report_id + finding_index + finding_rule`；服务端反查真实条目后记录
  `revise_design`，再启动同一 `fact_inventory_v1`）；B=面板"发起设定盘点"（底部动作条范式）；
  C=对话流自动提议（同一缺失只提一次、可关闭）。A+B 先行。
- AU-12 world_setting 物化 P2 债在本包收编：盘点提案采纳后按 06 §4.5 映射落位；works
  字段类提案（骨架/创作锚）落位=立项字段回写（该债的正向链路）。

### 3.4 假定生命周期（既有 AdoptionStatus 状态机 + 布尔位，不新建）

```
盘点/分析产出 → 一致性校验 → tentative 对象落库（Character/works；provisional_source=ai_assumption）
                              面板「暂定设定」区可见（tentative 且 provisional_active=false）
系统需要 + 分级放行（OQ2）  → provisional_active=true（开始注入，【暂定】标注）
作者确认              → status=accepted（就地转正，canon 接管；ADR-0019 INV-1 内）
作者否决              → status=discarded（停注入；同一要素不自动重提）
provisional_active 超龄 → 负债 finding 催办（审读报告渠道）
```

放行分级（OQ2 拍板）：required 事实（如主角）的假定自动 provisional_active+即时通知；
recommended 事实的假定等作者放行。记忆类假定无持久态，直接在注入期以【暂定】文本存在，
确认时走 seed 采纳落 memory。

---

## 4. 消费面（探索面同步律逐条答）

| 面 | 接入 |
|---|---|
| 写作/规划 prompt | §3.1 判定输出（守则/假定标注/骨架段）经既有 context 通道注入 |
| 判断 call1 | 骨架字段随 work section 自动投影（CA01 通道） |
| 探索面 | 暂用态角色随 characters 面按标注呈现（既有 facet 加"含暂用"视图，不新增面）；
  负债 finding 进审读渠道；**顺手修复既有缺陷：`query_help` 字串仅列 8 面漏 ledgers
  （模型看不见第 9 面）** |
| 面板 | 「暂定设定」区=既有档案面板按 tentative+provisional 过滤出的视图（AU-12"待确认"
  范式复用，非新面板对象）+负债 finding 进审读报告卡（既有载体） |
| trace | design_missing 与假定注入进 trace_summary（why 可解释） |

---

## 5. 不变量

- **I-G1 判定机械性**：manifest 判定与负债规则对同一数据现状输出恒定；模型不参与判定
  （参与的只有盘点提炼与守则外的叙述）。
- **I-G2 假定非权威**：暂用态（tentative 且 provisional_active）的对象不算 canon——
  档案权威区/记忆召回/写作事实层只认 accepted；暂用态仅经【暂定】标注通道注入。
  转正唯一路径=作者确认→status=accepted（ADR-0019 INV-1，就地转正）。
- **I-G3 标注完整性**：ACTIVE 假定注入必带【暂定】标注与依据；无标注注入=违约
  （机器可验：prompt 采样断言）。
- **I-G4 缺席不虚构**：缺席守则只声明缺席与行为约束，不得包含具体设定内容（有内容=该走
  假定或提案通道）。
- **I-G5 提案零新径**：盘点提案集只使用既有 artifact 家族与既有采纳边界；无新写入通道。
- **I-G6 探索可达**：暂用态对象/负债 finding 与对象落地同批探索可达（08 §8）。
- **I-G7 零新实体**：本包不新建存储实体；工作假定=既有实体 tentative 态+标注字段，
  负债/manifest=逻辑，盘点=既有 seed+run 壳复用（阶梯：状态→字段→读取通道→才新建）。
- 修订：VS-00F I-L1 措辞扩展（§3.2）。

---

## 6. 验收家族

**已定（OQ6 用户拍板）**：扩展 AU-13（负债规则=审读扩展，场景续 SC-AU13-D*）+ 新立 AU-14
（盘点与假定——作者补全回路）；四方边界：记忆事实（AU-09）/立项档案（AU-12）/进度账面
（AU-13）/补全提案与假定（AU-14）。场景草案（随 CP 立档）：

- SC-AU14-A1：空档案书写至 N 章 → 负债 finding（主角未物化）→ 处置"发起盘点" → 提案集
  → 逐项采纳 → 弧光账开始记账（地基真空病例的产品级修复回路全链）。
- SC-AU14-A2：盘点提案未采纳期间 → 主角假定 ACTIVE → 写作 prompt 带【暂定】→
  作者否决 → 注入消失、写作回缺席守则。
- SC-AU13-D1：骨架缺位 finding → 对话流补目标体量 → 规划 prompt 带骨架段+收官守则 →
  扩章批不再产终局章（百章标本重放先证）。

---

## 7. CP 路线（每 CP 百章标本重放验证靶；标本只验不标定）

| CP | 内容 | 标本重放靶 |
|---|---|---|
| CP0 | **done（2026-07-23）**：本包冻结重构（零新实体）+同批修订（08 NEM-GAP-08/VS-00C design_missing/VS-00F I-L1 修订+负债规则续编/06 absent 守则化+requires_confirmation 切分）+AU-14 立档+AU-13 D 系登记；00c atlas 与 ADR-0018 白名单随 CP1 实际事件名回填 | — |
| CP1 | **done（2026-07-23）**：CapabilityFactManifest（主角 E07/prose+plot_outline）+MissingPolicyResult design_missing 档+AbsenceDirective 缺席守则+机械准备注入+context.fact_completeness.done 留痕 | **重放 PASS**：真实读端口读百章标本 characters=0→主角缺席守则注入（artifacts/vs00g-replay/cp1-replay-2026-07-23.txt）；单测 domain 8+application 6 |
| CP2 | **R5 done（2026-07-23）**：主角未物化负债规则（ledger=design_debt，阈值 10 策略化，source_refs 指缺位查询[I-L1 修订]，处置=revise_design 引导变体）接入既有对账扫描+报告渠道。**重放 PASS**：百章标本 characters=0→R5 与 R3/R4 同产（artifacts/vs00g-replay/cp2-replay-2026-07-23.txt）。**R2 登记**（无设计接管需人物栏结构化提取，延后）；**R6/R7 随 CP3**（依赖全书骨架字段） | 重放：百章标本产"主角未物化" finding ✓ |
| CP3 | **done（2026-07-23，R7 除外）**：works 增 target_length/planned_volumes/serial_form（CA01 链路全复制，零新表）+WorkSkeleton domain（骨架段+收官守则[距目标禁终局]）+plot_outline 规划注入+探索面 profile 三行+**R6 骨架缺位负债规则**（profile 读容错降级）。**重放 PASS**：百章标本 R5+R6 同产（characters=0+旧 schema 无骨架→主角未物化+骨架缺位，artifacts/vs00g-replay/cp3-replay-r5-r6-2026-07-23.txt）；单测 domain 6+application 3+R6 4。**R7 提前收官延后**（需章标题/功能定位密度判定，接章计划 reader）→ **已于 CP6 补齐** | 重放：R5+R6 同产 ✓；收官守则注入单测验证 |
| CP4a | **done（2026-07-23）**：逐项采纳白名单扩展（per_candidate_type? 从 character_seed 扩到全 seed 家族 world_rule/foreshadowing/style_rule/constraint，收编 H13）——盘点提案逐项采纳前提件 | 单测 4 |
| CP4b-1 | **done（2026-07-23）**：FactInventoryService 提炼引擎（材料装配→提炼 prompt→provider→结构化提案[角色/规则/伏笔]+坏 JSON 携片段重试；provider 可注入确定性可测）；单测 6 | 提炼引擎单测 + live 验证 |
| CP4b-2 | **done（2026-07-24，主动触发 B 核心链）**：在既有 live 提炼验证之上接通 `fact_inventory_v1`（model-drafted plan + mechanical inventory）、已采纳材料读端口、三类既有 seed 提案集、`start_fact_inventory` Channel 动作与作品档案底部入口；SC-AU14-B1 外部 Tauri 核心链 PASS：4 个独立 pending（角色 2/规则 1/伏笔 1）、提案阶段零写入、只采纳角色 1+规则 1 后档案投影精确为 1/1/0，另两项仍 pending。**计划内余项**：全书规划字段建议与 CP5 暂定候选/生命周期，未覆盖前 AU-14 不标 done。 | 提炼质量 live PASS ✓；主动 run+逐项采纳页面链 PASS ✓ |
| CP4c | **done（2026-07-24，finding 触发 A）**：`protagonist_undermaterialized` 的 `revise_design` 变体显示「发起盘点」，单次命令绑定活跃报告条目并启动既有 `fact_inventory_v1`；SC-AU14-A1 外部 Tauri 全链 PASS：空档案 10 章触发唯一 finding，逐项采纳主角沈砚后角色档案可见，下一章正文采纳令弧光账首次出现沈砚，且不倒灌历史账面。 | finding→盘点→逐项采纳→后续正文→弧光起账 PASS ✓ |
| CP4d | **done（2026-07-28，全书规划字段建议——OQ4 三类之二）**：盘点对缺位规划字段（target_length/planned_volumes/serial_form）同批产 `work_skeleton_suggestion` 提案（artifact item 带结构化 skeleton_field/skeleton_value 槽位，循 narrative_role 先例；只建议缺位字段，flow 双保险过滤）；逐项采纳=works 立项字段回写（AdoptionRepository work 分支，mutation 留痕+optimistic revision，不写记忆/档案对象）；档案概览新增全书规划三行（作者可见后果面）。SC-AU14-B1 扩展 PASS：5 pending/15 actions，采纳规划建议后概览显示目标体量，未采纳字段仍空。 | 单测 domain/common/service/flow/persistence 全绿；SC-AU14-B1 扩展 Tauri PASS ✓ |
| CP5 | **CP5a-d done（2026-07-28）**：a=characters 加 provisional_source/active 两字段（migration+ProvisionalSource 枚举 codegen）+WorkingAssumption 域策略（OQ2 分级放行/canon 优先门禁/同批同名一致性/OQ3 寿命阈值/【暂定】标注）；b=盘点 PROTAGONIST 候选物化暂定角色（required 自动激活+即时通知；canon 在场/同名守卫集中持久层；失败降级不断主链）+采纳同名收束（character_seed 采纳遇同名假定行就地转正，两确认路径收敛零重复行）；c=可标注注入通道（激活假定计入在场判定、缺席守则让位、【暂定】段注入期临时文本；**百章标本重放双靶 PASS 零写入** artifacts/vs00g-replay/cp5c-replay-2026-07-28.txt）；d=「暂定设定」区+一键确认/否决（channel get_assumptions+confirm/discard_assumption 作者动作）。e=SC-AU14-A2/A3 外部 Tauri PASS（AU-14 4/4）。**余项**：触发 C（对话流自动提议）、寿命催办负债规则、works 级假定（行级标注歧义待定形）、记忆类假定注入富化 | SC-AU14-A2/A3 ✓ |
| CP6（R7 收口） | **done（2026-07-29，CP3 遗留的 R7 补齐）**：`premature_finale` 提前收官负债规则（域 `LedgerReconciliation.premature_finale_finding/3`：进度<70% 且末 5 章标题/`chapter_role` 含终局/大结局/完结/收官/落幕 → ledger=design_debt、severity=warn、处置 revise_design、refs `chapter_plan:<seq>`；target_length 缺位时整体让位给 R6）+ R8 假定寿命催办。**M4b 短跑真实模型 PASS**：盘点 13 提案→主角沈洛就地转正→**规划三字段回写 300000/2/连载**→R7 对第 12 章「第一卷终局」开火（进度 7%），且 R5/R6 因缺口补上而正确消失——治漂移全链在真实模型下首次走通（`artifacts/novel-output/m4-dogfood/m4-audit-2026-07-29.md` §4b）。**短跑顺带修两个产品缺陷**：候选组采纳文案无视 artifact 类型；同名角色重复采纳堆重复档案行（源头 prompt 带已在档名单 + 采纳端同名升 require_confirmation 交作者裁决，**不按 name 静默 upsert**——同名≠同一人）。 | M4b 短跑真实模型 R7 开火 ✓；真实页面可见性并入 SC-AU13 审读场景 |

---

## 8. 裁决记录（2026-07-22 用户拍板 + 建议默认）

- **OQ1 manifest SSOT 载体**：首版契约表（§2.1）+代码 module attr 镜像，稳定后 schema 化（默认取建议，可回滚实现细节）。
- **OQ2 假定放行 = 分级**（用户拍板）：required 事实的假定自动置 provisional_active+即时通知；recommended 事实的假定等作者放行。
- **OQ3 阈值默认**：R5=10 章、R6=20 章、假定寿命=10 章（来源 milestones §4.4 节拍推导，非狗粮标定；全部策略化可调，I-L4 阈值路径）。
- **OQ4 盘点产出 = 三类全产**（用户拍板）：一次盘点同产 档案提案（seed 家族）+骨架字段建议+工作假定候选。
- **OQ5 引导物化处置 = 复用 revise_design 变体**（携带盘点入口，不动 VS-00F 四枚举）。
- **OQ6 验收家族 = AU-13 扩展（SC-AU13-D*，负债规则）+ 新立 AU-14（盘点与假定，作者补全回路）**（用户拍板）；四方边界：记忆事实（AU-09）/立项档案（AU-12）/进度账面（AU-13）/补全提案与假定（AU-14）。
- **OQ7 用户可见命名**（用户拍板 WorkingAssumption）：设定盘点=「设定盘点」；WorkingAssumption=**「暂定设定」**（面板"待确认假定区"=「暂定设定」区，注入标注=【暂定】）；全书骨架用户可见词=「全书规划」（待 ui47 落地时再定，非承重）。
- **OQ8 存量书稿导入 = 本包不做**，登记独立 slice（盘点是其核心引擎，先建引擎）。

---

## 9. 复用 vs 新造先例映射总表（三路排查产出，出处见各 sweep 记录）

| 构件 | 判定 | 先例 |
|---|---|---|
| 完备性判定 | **复用+扩** | VS-00C MissingPolicyResult 四档+VS00C-I9；ADR-0025 机械准备判据 |
| 缺席守则 | **新造（有语义先例）** | 06 §5.0 absent"明示缺失"；narrative_role"诚实报缺口不默认第一角色"；探索面"诚实缺席"文案 |
| 负债规则族 | **复用框架+扩规则** | VS-00F §3 finding 结构/处置枚举/审读渠道；R2 收编；I-L1 措辞修订 |
| 盘点 run | **复用壳** | ledger_reconciliation_v1+start_full_review 范式；ChapterSummaryGenerator 提炼先例 |
| 提案写入 | **纯复用** | 06 §4.5.2 seed 映射全套；VS-04 system action 来源位；ADR-0019 INV-1 |
| 逐项采纳 | **复用+白名单扩** | adoptable_units（Order53）；H13 登记收编 |
| 盘点交互 | **复用** | 45§2 引导流+§4.3 读文本→提取→确认卡 |
| 工作假定 | **复用既有对象 tentative 态+2 字段（零新实体）** | Character/works 既有 AdoptionStatus 状态机+多维字段；消费侧硬过滤 tentative 现状即改动点；2026-07-23 用户"慎重新增实体"拍板 |
| 假定语义切分 | **切分 ×3** | CreativeOutputSelfReport.assumptions（同名不同物）/06 §5.5 requires_confirmation（材料 vs 假定）/AU-09 记忆类假定走注入期文本不落 memory_items |
| 全书骨架字段 | **复用清单+CA01 链路** | 34 §4.1 目标字数/预计卷数/更新频率（唯一设计先例）；CA01 接入点清单 |
| 收官守则 | **新造** | "收官/连载形态/目标体量"设计树零先例；"终局"与 ADR-0023/0024 run 语义同词异义（切分） |
| 探索面扩员 | **复用路径** | ledgers 第 9 面全路径；顺手修 query_help 8/9 面缺陷 |
| AU-12 P2 债 | **收编** | world_setting 物化回 works 字段（四处登记） |

---

## 10. 冻结时同批修订清单（比照 ADR-0026 :63 先例）

- `08-novel-element-model.md`：§4.1 增全书骨架要素（或 NEM-GAP-08 登记）+§6.2 表更新+
  §8 序位注记（序位 4 扩批/序位 6 部分提前）；
- `VS-00C`：§3.0.3 MissingPolicyResult 增 design_missing 类别+§3.1 L3/L4 注记假定标注层；
- `VS-00F`：§3 负债规则族续编+I-L1 措辞修订+处置"引导物化"变体注记；
- `06`：§5.0 缺失枚举语义注记（absent 守则化）+§5.5 requires_confirmation 与假定切分注记+
  §4.5 盘点提案来源注记；
- `00c-state-and-contract-atlas.md`：对象/不变量/事件回填；
- `21-novel-object-model.md` / Character schema：加 provisional_source/provisional_active 字段注记；
- `ADR-0018`：module 白名单（inventory 事件族）；
- 验收：AU-13 扩展 D 系+AU-14 立档（OQ6 定后）+author/README 边界行；
- `ui/43`：面板假定区/盘点动作注记；`ui/47`：新用户可见词（OQ7 定后）。

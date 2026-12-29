# B54：故事时间与时点状态读模型

- 状态：**doing（2026-12-12 CP0 已裁决 C；CP1a 确定性行为/来源/三wire机制通过，§7.3 两轮真实核对未通过。§7.5 三处试读原文相符，船期仍有越过原文的判断。§7.6–7.8 已核《雾渡》第八章的簿子与船期，Flash 与本地均复现跨日偏差。第四稿仅试采，回滚后四稿仍待裁决。§7.9 已核《归乡》便条的写作日与阅读日。CP1b/CP2–3 后续，未冻结持久化 schema）**。 2026-12-27 作者指出 15 的现行机制有根本性缺陷，已确认[持续管理定位](B54-continuity-time-and-state/timeline.md#story-time-delivery)及[50 项资料分工与维护原则](B54-continuity-time-and-state/timeline.md#time-material-delivery)。[五次实际调用](B54-continuity-time-and-state/timeline.md#time-tool-consumption-review)和未通过范围保留。 2026-12-28 确认[15 方案 C 与迁移条件](B54-continuity-time-and-state/timeline.md#time-tool-migration)，生产未切换。
- 登记日期：2026-10-27；来源：连续性设计包含 `timeline_event/state_snapshot`，生产尚无同名对象，MemoryItem/Ledger 可能承接部分语义但没有 Accepted 映射。
- 上游：`docs/design/domain/22-continuity-model.md`、`docs/design/notes/2026-10-26-story-timeline-management.md`、[B39](B39-evidence-seeking-authoring.md)、[B56](B56-quality-maintenance-gates.md)。


## 分文档入口

[全部子文档](B54-continuity-time-and-state/README.md) · [当前排期](../NEXT.md)

按本次操作打开下表中的原文。各步的进度、反例及验收记录随对应子文档维护，整体状态、共同约束和剩余范围仍归本任务。

**执行步骤**

- <a id="time-relation-capture"></a><a id="time-relation-entry"></a><a id="time-relation-input-review"></a><a id="structured-time-relations"></a><a id="time-relation-instructions"></a>[整理一条可复用的时间关系](B54-continuity-time-and-state/capture.md)
- <a id="time-relation-correction"></a><a id="time-correction-instructions"></a>[更正时间解释与错误关联](B54-continuity-time-and-state/corrections.md)
- <a id="character-state-delivery"></a><a id="character-state-scope"></a>[指定时点的人物处境](B54-continuity-time-and-state/state.md)
- <a id="time-tool-consumption-review"></a><a id="story-time-delivery"></a><a id="timeline-authoring-review"></a><a id="time-material-delivery"></a><a id="time-tool-migration"></a>[故事时间的取得、推算及入口迁移](B54-continuity-time-and-state/timeline.md)

**原阶段记录与证据**

- <a id="6-cp0-现状与设计复核2026-12-12f7ff00e4评审稿"></a>[CP0 时间需求及已有依据](B54-continuity-time-and-state/basis.md)
- <a id="7-cp1-详细设计与首个纵切2026-12-12"></a><a id="73-cp1a-真实原生实模消费验收2026-12-12f77efdc6未通过"></a><a id="74-统一创作-agent-的续写依据2026-12-12进行中"></a>[CP1 实施、原生验收与真实消费](B54-continuity-time-and-state/cp1.md)
- <a id="75-雾渡三处试读"></a>[《雾渡》三处试读及船期核对](B54-continuity-time-and-state/readback.md)
- <a id="cp5-guixiang-note"></a>[写前准备与《归乡》便条对照](B54-continuity-time-and-state/comparison.md)

## 适配单主 Agent 的启动条件

原延期条件为 B39 CP4 的真实求证与实际需求。2026-12-12 现单主 Agent/S0–S4 已在 P1 取得本领域所需的真实按需读取、来源与结构保真证据，并出现即使实际供应原文仍误组时间/物件关系的具体失败，作者要求由对应任务承接。因此前移本任务 CP0，不机械等待 B39 全批结案，不代签其 CP4/AU-15 或本任务后续 CP。完整故事时间模型仍需按 CP0 结论及真实消费者核定。只有现有能力不足以稳定回答具体时点问题时，才讨论附稳定原文锚点与版本的派生对象/读模型。

### 2026-12-12 真实触发与初始边界

证据由 [P1 S5 第七章检查点](VS00D-G-GAP-RECONCILIATION.md#领域对象与模型请求结构保真治理2026-12-11doing) 持有，不复制原稿为第二事实源。f583bdee/0183ad1b，真实 Mac Tauri + Splash `local/Q5-PLE8`，第七章 run_mxjboxln_3、修订 run_mxjbtnwg_6oh。已采纳第1章《归》规定初九卖铜秤、回家打开空布包、次日送出，原文“用了三十年”的是铜秤，烙字的另为半块木头；第6章《谢》仍是明早拟走、尚未决定推迟。第7章首稿 `art_mxjbrndw_5ss` 同一人物说秤未过夜又说搁过一夜，且把木块的烙字移植到布上。第一次真实局部修订 `art_mxjbud4o_7ld` 修正上述两处，但仍称收秤时留下布，与第1章后续布包交接时序有疑义；“前几日”与初九、十九病故、廿七收讣文及数日行程不相容的风险待具体时点核实。不能因缺证判某个角色说谎或虚构确定的日历/布包流向。第1章有关原文已在真实请求中供应，结构与来源精确对账通过，故不是仅凭本次表现认定传输丢失；这是时间关系/对象身份理解与状态承接的实际缺口，不证明增加时间对象必然改善文学质量。S5 正式6章，两个第7章候选保持 TENTATIVE，未定稿。

目标不是时间轴面板，而是让模型在指定故事位置有可信、可求证、可重算的事件关系与时点状态。首个切面以真实事件的相对/绝对时间、物件身份及交接先后为验收样本，核同一对象不同事件的合法关系；区分实际发生、角色陈述/推断、计划与未知，不因文本角色断言直接变成 canon。遵循领域21 §2.5 的对象能力/不变量：若需要时间关系对象，由唯一责任组件拥有关系求值、先后/区间推导、矛盾/未知判断和修订失效，不让消费者自行解析 JSON/摘要后猜时序。时点状态由同一已确认事件及来源派生，不成为另一正文事实库。CP0 先核原责任及真实需求，CP1 再经设计确定是否复用、映射或新建；实际模型消费沿现 read_archive/read_chapter/search_prose、RequestIR/AgentTools，不固定灌入全书。B42 分离实际供给与文学理解证据，B67 处理真实原稿修订的派生失效，B56 CP3 处理作者可见冲突提醒/裁决，不重复 B39 求证或强制自动审查所有章节。

**实际查重（CP0 开工输入，未结案）**：当前生产 `WorkArchiveService.facets` 九类 profile/structure/chapters/characters/foreshadowing/rules/stats/outline/pending；`MemoryItem` 有 CURRENT_STATE/PLOT_FACT 类型与 valid_from/valid_until 等有效窗口；ChapterSummary 与正式源 hash 绑定。现库存在 memory_items、chapter_summaries、ledger_entries 等表，未见 timeline_event/state_snapshot 表；现源码未发现活跃 LedgerEntry、NarrativePosition.timeline_node_id、timeline_and_state 或 RECORD_TIMELINE_EVENT 的业务实现，旧设计中的名称/表存在不能证明现役消费者。待 CP0 进一步核实际 memory/ledger 字段、读取与作者操作、章序/时间含义和当前 Agent 输入，不恢复退役模块或重复实体。**独立首个验收**：从同一真实前文抽取带原文来源的“初九卖秤→回家打开空包→次日送出”约束与未决定船期，识别候选中的冲突和不确定性；保持真实物件身份，不自动补造日期、交接事件或修改正文；以实际 Tauri 自然续写/修订前后的请求、可用约束、独立文本核对及修订范围证明是否减少同类返工。保留原“3天+2星期=17天”、模糊几天/倒叙/角色知情/修订失效反例，首期不必实现所有历法或多线。现阶段只排 CP0，未批准新数据表或大型时间引擎。

## 1. 为什么不直接建表

“没有同名模块”不等于语义完全缺席：

- `CURRENT_STATE` 记忆、ChapterSummary、章节有效窗和现库的 `ledger_entries` 是待复核的可能承接者；当前未证独立 LedgerEntry 运行 owner。不能把章节有效窗或摘要当作故事时间。
- 历史 `NarrativePosition.timeline_node_id` 无现役生产消费者，不能仅凭旧名称恢复字段。
- `timeline_and_state` 质量门仍仅设计，不能反推必须先建 timeline_event/state_snapshot。

在核定具体时间关系能力及真实消费者之前，直接建表只会得到另一个 APP 无法可靠消费的容器。必须先回答：现有对象能否通过状态/字段/新读取通道表达需求，缺的是事实本体、时间关系计算、来源版本还是实际消费者。

## 2. 启动条件与开工七问

### 启动条件

- B39 CP4 的本领域证据条件以 S5 真实 read/projection、实际模型使用与失败证据启动 CP0；B39 全部验收仍开放。
- 保留“3 天＋2 星期＝17 天”的独立关系推导判据，及 P1 已有真实时间/物件反例；不为补开工条件重复已经证明的模型读取。
- 核现有 MemoryItem/摘要/有效窗/残留账面实际职责，证明最小缺口与真实消费者，再决定建立、映射或退役。

### 七问

1. **Contract**：22 的事件/快照边界、08 三态、AU09 有效期与 B39 证据契约。先复用既有实体状态/字段/新读取通道，确有必要才论证新对象。
2. **Invariant**：故事时间与叙述顺序分开；来源版本可追溯；模糊时间不硬补精确值；Observation 不自动成为 canon；新对象若产生必须同批可被模型探索。
3. **Boundary**：优先 application 读模型与既有 persistence；domain 纯时间关系计算；web/frontend 复用探索/档案；不以新增表为默认，不提前建第二事实源。
4. **Consumer**：后续规划/正文/修订模型，随后是作者查询与质量门。
5. **Proof**：先证明通用读取与观察回流，再证明结构化时间关系确有必要；精确累计、模糊保留、来源版本、恢复与真实页面；无真实消费者不建对象。
6. **Acceptance Driver**：真实 Tauri 自然创作与查询，核对模型请求、观察、输出与来源；产品验收感知逻辑 **no**。
7. **Exploration**：若物化时间事件/快照，必须同批进入探索目录与引用链；不能只入固定携带或只做面板。

## 3. 预计 Checkpoint（启动后细化）

| CP | 范围 | 状态 |
|---|---|---|
| CP0 | 现有实体四步阶梯复核、最小缺口/实际消费者/反例/退役候选及方案方向 | done（2026-12-12 作者同意 C，§6 证据） |
| CP1 | CP1a 时间关系纯值行为+实际主Agent查询纵切；CP1b 时点状态与必要持久化详细核定 | doing（§7.1/7.2 机制通过，§7.3 两轮原生/实模消费未通过；§7.5 原文相符，改期是否落实仍待查证。CP1b 未签收） |
| CP2 | 规划/正文/修订真实消费、探索与恢复；倒叙/多线只在后续明确范围，不强行首期全覆盖 | deferred |
| CP3 | 与 B56 的质量门对接：时间/状态冲突有依据、作者裁决，不静默改写正文；若决定替代/退役则同步旧设计 | deferred |

## 4. 非目标

- 不先建 timeline_event/state_snapshot 表，不把 08“已覆盖”当实现，不把 run snapshot 当故事快照。
- 不重复 B39/VS-00K 的通用求证架构，不以时间线专用 packet 代替探索。
- 不把 CURRENT_STATE 或 LedgerEntry 的章节进度当故事内日期/时长。
- 不在首期强求全历法、全倒叙、多线并行或“提前三天影响分析”。
- 不把质量门 I10 与对象建设混为一谈。

## 5. 验证与恢复

- 决策前必须有 B39 的真实证据：模型能找到并消费时间表达，而不是 APP 预装答案。
- 若新建对象，须证明既有实体无法承担不变量，并同批实现生产写入、读取、探索、来源与真实消费者。
- 若既有对象足够，更新 22 的映射而非强建表；若退役，明确由谁承接时间/状态语义。
- 恢复时先读 B39 CP4、22、AU09 有效期与 B56，不能从对象名直接开始建表。

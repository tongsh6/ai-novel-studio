# 世界观与世界规则落地范围定稿时的场景与实现对照

> 2026-12-27。作者已确认[世界观与世界规则 38 项落地范围与维护原则](../domain/41-worldbuilding-and-world-rules.md#world-implementation-scope)。本页保留当时的实际创作场景、源码、夜渡试写和改稿对照。分项取得方式随后按方案 D 定稿，三项工具详细指令已整体定稿。实施与验收见 [G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-scope)，排期见 [NEXT](../../../tasks/NEXT.md)。

[实际场景](#world-cases) · [设计与实现](#world-baseline) · [38 项逐项去向](#world-items) · [改三处，各影响什么](#world-revisions) · [工具和任务](#world-tools)

**从一句“入夜没人过河”开始。** 写码头散场时，船夫收篙、茶棚熄火就可以写出暮色里的冷清。写弟弟必须过河送药时，才要查清是找不到船、船家不接客、城里有禁令，还是船一离岸就会沉。没船时要找船，有禁令时可能求取特许，遇到必沉的规律还得另寻办法。作者还没定原因时，主创可以写他先去敲船家的门，保留下一步的余地。

<a id="world-cases"></a>

## 1. 先看真实创作中哪一处会写错

中列复核项目已有的作者反馈、正式章节记录或历史实窗结果，右列是对维护责任的判断。此处仅复核现有记录和代码，没有新跑模型或桌面，也没有把作品中的制度当作真实史实。

| 实际记录 | 能支持的事实 | 在后文怎样用 |
|---|---|---|
| [《西门听钟》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1565-L1566) | 查章只能确认赵叔说钟倒走。作者另请拟全书规则时，稿中多了“逆时针”这一细化 | 第一次按人物说法处理。规则稿可提出机制，须分清新增解释。钟针反向、时刻倒退和整座城时间倒流需要不同依据 |
| [第 62 章旧户号](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4545)和[第 63 章试行](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4551-L4552) | 门牌曾重编，凭今天的号码找不回旧户。齐先生收卷仍不准报官，凭帖未补齐，只准试行验秤。韩本人签名 | 查找旧址需考虑制度变化。能试行、获正式资格、可以报官分开查。不能因一次收卷就假定各地都已承认其身份 |
| [第 65 章代跑](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4566)与[第 66 章告假](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4573) | 韩代跑几处，仍有四家待验。齐先生给张病假，不许过旬，伤好复验。药铺另免去这次药费 | 代跑不授正式验秤资格，病假不免除剩余责任。药铺的一次照顾可以写出人情，不能据此建立所有验秤人免费取药的制度 |
| [第 73 章告示](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4624)与[第 75 章《下水》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4636-L4639) | 告示列济安栈协力，未证实掌控全部水埠。韩岳勋去上游下一县，作者纠正下水船等问题。当地查来路、住店要保，复查公秤后段把头愿担保 | 认准此行方向可以避免重复绕路。保人要求先限于已经写到的地方和事情。她争取到担保是人物解决当地难题的行动，不能据此写成“会验秤者一概免保” |
| [第 53 章初学](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4484)、[第 64 章保簿](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4557-L4559)与[第 74 章验秤](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4628-L4632) | 基本功在围堵时起到作用，人仍受伤。伤势尚未恢复时，后稿改成客人提斗、张看秤报数 | 分开世界里的力量机制、本人学过什么、眼下身体允许做什么。一次护住簿子不足以新增境界、突破或普遍免伤的规则 |
| [历史替换与重开](../../../tasks/slices/Q1C-adopted-content-revision.md#L44-L52) | 在合成作品中，同一旧规则拟了两版，选“两声”后另一份基于旧版的“三声”不能覆盖。重开仍读到“两声” | 复用已验证的目标与版本核对。未验证故事中曾有一段时期只响一声，不能把两个修订版本直接当两段历史。历史界面和字段只证明当时操作 |

**规则存在、进入模型请求和被正确使用分别核实。** [前 50 章阶段观察](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4463)按各章正式稿对应的交稿请求逐字比对八条世界规则，11 章命中全部八条全文，39 章没有命中任何一条完整原文。不能据此判定其余章节都没有等价依据或违反了规则。现有材料的实际供给沿 G1 核查，新增字段不能代替这一步。

<a id="world-baseline"></a>

## 2. 已定设计、当前实现和待决定事项

**已有设计。** [34 §4.10](../domain/34-novel-element-field-priority.md#410-worldbuilding--worldrule)与[41 §2](../domain/41-worldbuilding-and-world-rules.md#2-同一份资料怎样分工)确定总览按需形成，值得反复使用或单独改动的背景用自然语言分项，硬规则独立结构化，关联已有资料。总览可以随依据重新归纳，作者原件保留。制度即使具有约束力，人物仍可能违反。已经发生的事件、人物相信的事、给读者的线索和作者要求的写法各有归属。

**已定的三个方案与工具分工。** [11A、11B 输入方案 C](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#world-rule-structured-input)以完整自然语言条文为主，有独立用途的重要信息按需结构化。[一致性方案 B](../domain/41-worldbuilding-and-world-rules.md#world-rule-authority)以作者正式采用的完整条文为准。不符或待核的辅助分项及依赖计算停用，同版重新核实后恢复。只要目标、授权及正式事务成立，辅助分项尚待核实不阻止条文本身生效。修订待审稿并不改变正式规则。[分项取得 D](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#world-rule-part-selection)已确认，09G、11A、11B 的[具体指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#world-rule-instructions)已整体定稿。

**当前实现。** 按 `6e9c5196` 的生产源码复核[原实现对照](2026-12-27-worldbuilding-and-world-rules.md#2-当前实现及实际观察)。代码证明现有入口能表达什么，真实模型是否取得并正确使用仍需逐次核实。

| 已有能力 | 当前能做什么 | 核实到的边界 |
|---|---|---|
| [作品概况](../../../apps/novel_domain/lib/novel_domain/work_profile.ex#L4)、[大纲](../../../apps/novel_domain/lib/novel_domain/outline.ex#L8)、[作者取舍](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L107) | 保留前提、主题、基调、简介、卷章规划、原话及条件，另可回读正文 | 没有看到完整世界总览、地域或行业背景的统一独立查改入口。取舍可指导创作，不能代替正式条文的替换回执 |
| [现行类型](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L4)、[资料结构](../../../apps/novel_persistence/lib/novel_persistence/schemas/memory_item.ex#L14) | 有条目编号、作品、类型、范围、状态、内容、摘要、标签、来源类型、版本和替代指向 | `WORK` 表示本书归属。条目可只管一处渡口。地域、时段、阈值、例外等现可写在内容里，未见通用的分项比对和条件求值 |
| [分类](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6)、[查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267)、[档案结果](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L423)、[档案界面](../../../frontend/src/components/archive/ArchiveDrawer.tsx#L266) | 用 `read_archive` 的 `rules` 查本书当前已确认的世界规则、风格规则、创作约束。剧情事实和伏笔同走另一分类。返回带版本的条目，界面可以展示 | 当前列表按资料更新时间等排序，不能按故事中颁令、施行和废止的先后使用。按范围读到的片段与完整条文区分 |
| [实际提案](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209)、[完整材料](../../../apps/novel_application/lib/novel_application/archive_read_basis.ex#L28)、[替换核对](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L1590) | 共用 `propose_world_setting`。新增明确所属五类之一，替换须读到本书同版的完整有效世界规则，提交完整新内容 | 未见独立的 09G、11A、11B 实发入口。跨页的 `part_index`、`part_count` 用来收齐原件，不能说明已有触发条件、代价等语义分项 |
| [手改内容](../../../apps/novel_domain/lib/novel_domain/author_action_input.ex#L115)、[目标核版](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L181)、[正式替换与新增](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881) | 替换时再核旧值和版本，新条目指向旧条目，版本递增，沿用原标题、类型、标签和档案范围。旧版退出日常读取 | 尚未核到独立撤下和恢复、按故事时期自动换法、独立编辑豁免条款，或在手改后停用失据分项并经重核恢复的完整能力。尚无完整的后文影响判断 |

**任务现状。** [G1](../../../tasks/slices/VS-00G-fact-inventory-run.md#knowledge-delivery)核当前方向、有效全书规则和已有大纲主线的实际供给，保留[已确认的供给方向](../contracts/VS-00C-creative-context-assembly-contract-pack.md#L656)。详细背景与证据按需查。[G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-delivery)核独立查改、分项及其后继使用。G1 可独立推进，当前百章观察与实际实施分开。

<a id="world-items"></a>

## 3. 世界观与世界规则 38 项实际落地范围

[正式定稿见领域模型 41 §6](../domain/41-worldbuilding-and-world-rules.md#world-implementation-scope)。下文用同一场夜渡对照改时辰、改行为及局部例外的影响。

<a id="world-revisions"></a>

## 4. 同一场夜渡，改一处会让谁换办法

沿[模型 41 的东渡口](../domain/41-worldbuilding-and-world-rules.md#43-一条规则怎样表达)试写。新令已经施行，此刻是二更后、三更前，弟弟没带牌，要送药过河。船夫与弟弟都知道禁令。以下对照只为说明写法，未写入作品。

> 新令施行后，东渡口二更至天亮不得载客，持县署急救牌者除外。违者经查实罚船主三日船钱。

**甲稿，保留原条文。**

> “三天的船钱，你赔得起？”
>
> 弟弟摸了摸腰，解下那根新换的布带，把药包系在船头。
>
> “我在岸上等。你到了那边，喊一声许澄。”
>
> 船夫从他手里接过布带，重新打了个结。
>
> “你这么系，过不了河心就散了。”

主创可以用一次重新打结写船夫态度的变化。弟弟尝试只送药，依据是禁令限定“载客”。原条文对运货没有给出肯定许可，仍需留意其他规定。船是否离岸、药有没有送到，也要等实际发生。

**乙稿，只把“二更”改作“三更”，假设作者决定从一开始就是三更。**

> 船夫朝更楼望了一眼。
>
> “还赶得及。”弟弟说。
>
> “你赶得及。”船夫弯腰去解缆，“我娘在那头上船，回来算哪一更？”

此刻尚未到禁渡时段，来回两程可能面对不同的限制。船夫的母亲是这版新增的情节。回程从对岸出发，先核对岸是否也在东渡口辖内，再看起禁以登船、驶离还是在途为准。没有依据时不能替作者裁定。可以保留船夫的顾虑，不能擅自换算精确剩余时长。

**丙稿，仍从二更起，把“不得载客”改作“禁止船只离岸”，其余条款照旧。** 没牌时只送药也无法据此绕过禁令。可以找能签发急救牌的人、改走陆路，或让船夫冒险。若改成船一离岸就会沉，则须核对机制与例外，普通冒险不能让这条规律自行失效。

### 4.1 作者说“改掉”时，先认准改的对象

| 作者要求 | 应当变化 | 应当保留 |
|---|---|---|
| “北岸冬天在祠堂候船，不在茶棚。” | 修改独立背景或对应原件，再核总览和引用它的场景。若还没有独立背景入口，明确现有改动范围 | 南岸背景、禁令与未授权修改的原章 |
| “这令从一开始就只管东渡口。” | 查准同一条正式规则，按 11B 的职责交完整替换稿。正式生效后检查旧章是否曾把西渡口也算进去 | 旧版本、独立条款、未改的时段、例外及处罚，不能无授权批改全文 |
| “新君即位那天起才废令。” | 关联故事内的变法，回写即位前夜仍核旧法。第十二章倒叙的旧事同理 | 旧法此前的效力与已有处罚，不能直接以当前版本覆盖过去 |
| “就今晚放这一条船。” | 查是合法豁免、私下放行，还是只想试一稿。确认只免哪一项 | 其他船、后来各夜、未豁免的义务，没写发现和追责时不补罚款 |
| “这版先把十年改成五年看看。” | 先改指定稿，正式采用后重核同版分项及依赖的计算。无同版依据先读条文 | 正式采用前的现行条文，独立规则与作者手改文字 |
| “先别交代牌的来历。” | 沿取舍和揭示规划处理。查读者能见的正文、称谓及伏笔 | 牌的真实来历、谁有资格、何时开始有效、角色实际知情分别核对 |

<a id="world-tools"></a>

## 5. 工具和任务的边界

按[第三组已定职责](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#other-knowledge-tool-boundaries)，09G 查本书正式世界规则，11A 提出一条新的独立规则，11B 面向已核实的同版真实目标提出完整替换。查材料、交稿、手改、正式采用和回查结果分别确认。普通讨论、指定稿修订、明确的作者取舍、角色证词、创作要求和伏笔各沿原入口。不能用新增同名条目代替目标失效的修订，不能把 09G 扩为所有背景资料的查询入口。

模型侧统一由 Application 提供工具。应用核作品、来源会话、目标、原件版本、权限、真实回执和续读范围。已定的模型续读方案使用 `cursor`，当前运行时沿原分页。跨会话重用本书有效资料时重核当前版本和本次授权。后台只处理实际交给它的材料。世界背景需独立查改时，G4 用真实作者操作核定已有入口能否承接。

**后续裁决。** 作者已确认[取得方式 D](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#world-rule-part-selection)。提案不另交通用 `parts`，已有资料优先复用，确需长期维护的部分沿[作品变化 Hook](../domain/25-maintenance-hooks.md#world-rule-hook)处理。三项工具的具体说明、参数与结果分别由工具契约承接。

**实施与验收。** [G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-scope)先复用同书新增、替换与回读，再核独立背景修订和条文分项。旧时点适用性沿 [B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)，变更后有效依据沿 [B67](../../../tasks/slices/B67-revision-aware-ledger-maintenance.md#knowledge-revision-delivery)，时间条件与状态沿 [B54](../../../tasks/slices/B54-continuity-time-and-state.md#character-state-scope)，跨章对照沿 [VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#growth-review-delivery)。已有工具可调用、材料实际送达、主创如何理解、成稿和作者返工分别验证。

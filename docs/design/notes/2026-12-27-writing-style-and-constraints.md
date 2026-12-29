# 写作风格与创作约束定稿时的场景与实现对照

> 2026-12-27。作者确认[模型 23 的 35 项落地范围与维护原则](../domain/23-style-and-author-intent.md#writing-implementation-scope)按方案 C 整体定稿。本页保留实际创作反馈、当时的实现、方案取舍与对照试写。实施与验收见 [VS-00G G5](../../../tasks/slices/VS-00G-fact-inventory-run.md#writing-requirements-delivery)，排期见 [NEXT](../../../tasks/NEXT.md)。

[作者场景](#writing-cases) · [原有设计与现状](#writing-baseline) · [35 项资料及判断](#writing-items) · [范围与改口](#writing-use) · [试写与验收](#writing-proof)

**定稿要点。** 主创先弄清作者希望这段文字给人什么感受、这次哪些事不能改变、约束到哪里结束。应用帮作者保住原话、对象、范围、版本和真实处置。作者只想改好一段时，改好就可以继续创作。对全书长期有效的要求要能独立查回，不能把本稿的一次修辞、模型总结或作者接受某一稿直接升级为长期规则。

<a id="writing-cases"></a>

## 1. 从作者的几句话判断要保住什么

以下复核已有任务中的实稿、反馈和操作记录，不推断其他章节、其他模型或当前运行都已达到同样效果。原记录是观察依据，最后一列是本次判断。

| 实际创作场景 | 已记录的结果 | 对资料边界的启发 |
|---|---|---|
| [第 39 章《第八日》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4329-L4339) | 作者想写韩岳勋和孩子在家里的一天，希望她有自己的事。首稿仍安排出门查案。改稿回到日常，若干局部要求却被登记为全书取舍，作者后来还得逐项撤销 | 写一章日常也能让关系发生变化。把本次不出门长期化，会直接堵住后面的调查。临时修改在本稿起作用就够了，真正的全书方向另外保留 |
| [第 41 章《浅处》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4352-L4354) | 作者纠正计日矛盾，要求别为照应第五日硬凑历法。这段局部反馈也被当作全书决定，后经界面撤销 | “这里别硬凑”影响当前推断和文字。可改为具体日期尚待查证，不能由此推断全书禁止使用历法或禁止呼应前文 |
| [第 45 章乌氏与孩子](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4393) | 作者明确说乌氏自己回来时，孩子应交母亲。原记录确认这是跨章有效的条件。对象引用的核对另有未决点 | 身处本轮反馈中的一句话也能是持续取舍。保留“如果她自己回来”的条件，不把它推成孩子从此不得由别人短期照看，也不因此重复提一条全书限制 |
| [第 64 章受伤](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4557-L4559)和[第 74 章验秤](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4628-L4632) | 作者既想看武学起作用，又不想突然成为高手。伤后客人提斗、张看秤报数。作者后来只想改秤的来历，保留其他段落 | 分开人物当时的身体限制、本章想写的成长分寸、作者选中的动作和最后只改一句的权限。仅凭一次认可，不能要求全书每次遇险都用同一种办法 |
| [第 75 章院门](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4636-L4639) | 韩岳勋离家后没看见张闩门。补出一次回来仍不合作者意图。最终让她看到门开，想起两人有约 | 视角规则决定她凭什么说，人物经历和所知决定她能说到哪里。改一处越界不必增写一段过去。只靠“全书少用旁白”防不住事实越界 |
| [76 章阶段复盘](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4651-L4653) | 第 61–76 章中，15 章有“灰上”，14 章有“火钳”，13 章有“秤”。地方调查有实际推进，武侠和穿越方向也有被稀释的迹象 | 分开词语重复、场景反复用同一种办法推进、核心阅读期待迟迟没回应。字面命中用来定位，不能据此加禁词或强制每章安排打斗 |
| [《倒走的钟》](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L1553-L1555)和[阿禾与药](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L3206-L3207) | 一次将传闻交付为伏笔，再引用它另拟风格规则。另一次正式采用稿件的同时保存了独立的延迟揭示要求，新会话能查回并讨论 | 传闻、怎样描写、什么条件下揭开分别处理。已经明确的取舍无需借提案再问一次。讨论正确仍需与下一稿真正做到分开验 |

<a id="writing-baseline"></a>

## 2. 既有设计与当前实现

### 2.1 先分清在管什么，再看它从哪里来

[21 §9](../domain/21-novel-object-model.md#L412)与[23 §20](../domain/23-style-and-author-intent.md#L582)把四种资料及优先关系确定为设计基础。[23 §21](../domain/23-style-and-author-intent.md#L596)仍保留具体字段、样本提炼、反馈合并及完整范围的设计空间。

| 模型 23 已有对象 | 原有用途 | 定稿用法 |
|---|---|---|
| 风格样本 `style_sample` | 作者原文、认可的参考和已采用正文片段 | 只借本次需要的特点。明确来源、可用范围和版本。喜欢某段对白不代表赞同其中所有技法 |
| 本书长期偏好 `writing_preferences` | 长期想保留的语气、节奏、禁忌和写法 | 整体基调和风格说明沿概况。已说定的偏好沿取舍，正式写作规则沿本书原条目。避免给同一意思制造多份可变副本 |
| 局部委托 `brief` | 全书某次任务、卷、章、场或一次创作的意图，有明确所指 | 按本次实际委托用在指定场景。即使一次任务涉及全书，例如“通读找重复”，任务本身不会成为长期文风 |
| 修改反馈 `feedback_patch` | 针对某稿、某段或某阶段的修正，先保留局部效力 | 以作者实际反馈和所指原稿为起点，记录改动和保留项。是否需要单独持久化，由跨轮修订、撤销等真实需要决定。多次重复仅提供讨论长期偏好的理由 |

四种资料说明来路和使用范围。正式写作要求另按**改变的对象**划分。用同一座钟举例。

| 作者表达 | 所属资料和用途 |
|---|---|
| “钟在城门落锁后倒走。” | 若已确认为世界规律，沿 41 和 09G 查。若只有赵叔说过，先按人物说法查 |
| “全书写钟声都从听者的反应写，不用旁白解释。” | 改变表达方式，属于本书风格规则。需独立拟稿时沿 11C |
| “全书不能用时间倒流消掉主角选择的后果。” | 限制情节解决手段，属于本书创作约束。需独立拟稿时沿 11D。钟仍可能倒走 |
| “这一场先别让读者知道为什么。” | 当前揭示要求。沿局部委托、39 和规划核对。若说定要等某个条件才揭示，则按实际范围保留作者取舍 |
| “就这段，删掉最后那句解释。前面的停顿留下。” | 指定原稿的反馈。保住原文与改动范围，不建立全书规则 |
| “能不能试试像第二章那样收尾？” | 参考原件并试写，不把样本中的视角、事件或长短一并变成要求 |

[第三组既定职责](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#other-knowledge-tool-boundaries)中，09H 合查正式的 `STYLE_RULE` 与 `CONSTRAINT`，保留类别。11C、11D 各自提出一条能独立决定的新增稿。“不许用全知旁白”限制写法，“不许靠失忆解围”限制情节手段。作者已明确决定直接沿原取舍，不重复提案。

### 2.2 当前生产路径的实际边界

以 `8eed6e89` 的生产代码和上述历史观察为基线。本轮仅做静态核对与设计，没有另跑应用、数据库、主创或后台。旧设计出现的字段、枚举和历史验收不自动代表今天的入口。能检索、被选作依据、进入实际请求和最终稿写得合意分别核实。

| 现有入口 | 能提供什么 | 缺口或限制 |
|---|---|---|
| [作品概况](../../../apps/novel_domain/lib/novel_domain/work_profile.ex#L4)、[概况界面](../../../frontend/src/components/archive/WorkOverview.tsx#L133)、[概况提案](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L230) | `tone_preference` 表达基调，`style_summary` 表达整体文风。题材、目标读者、主题、卖点和主目标另有位置 | 一段风格说明可以很有用。现有字段不保证多份样本可启停、单项偏好可单独回改或每轮都已供给 |
| [现行规则分类](../../../apps/novel_domain/lib/novel_domain/world_setting.ex#L6)、[正式查询](../../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex#L267)、[档案投影](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L423) | `read_archive` 的 `rules` 合读本书当前已确认的世界、风格、创作限制三类。可取得类别、原文和版本 | 尚未见独立 09H。规则的 `WORK` 是全书资料范围，不能用它表达只改本稿。正式规则读口也不自动列出局部指令或旧对话 |
| [世界设定共用提案](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L209)、[新增与替换](../../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1881)、[现行枚举](../../../apps/novel_foundation/lib/novel_foundation/enums.ex#L4) | 可经 `propose_world_setting` 分别拟 `style_rule` 或 `constraint`，经正式采用成为相应条目 | 现有替换只核世界规则。未见独立 11C、11D 或正式风格与约束的通用替换、撤下、恢复能力。历史文中的 `AUTHOR_PREFERENCE` 不能作为当前可读类型 |
| [主创指令](../../../apps/novel_application/lib/novel_application/session_history.ex#L19)、[作者决定的参数](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L45)、[实际范围与所指](../../../apps/novel_application/lib/novel_application/work_decision_tool.ex#L183) | 已要求本稿反馈随稿处理。作者决定可选原话，按全书或已读章确定范围，可关联有关对象、调整及撤回 | 并未覆盖卷、场、段和某次试稿的一整套独立有效期。具备章级选项不保证模型一定辨对。没有正式章位时，不能为了保存一句临时要求而扩大到全书 |
| [章场设计](../../../apps/novel_domain/lib/novel_domain/outline.ex#L8)、[当章准备](../../../apps/novel_application/lib/novel_application/outline_tool.ex#L88)、[历史构想](../../../apps/novel_application/lib/novel_application/reading_projection_service.ex#L184) | 可以表达章场情绪、人物议程、开头、结尾、信息释放、感官和预期篇幅等。可以回看已有工作设计 | 写前设想、作者给的要求、实际稿件、最终阅读效果各有区别。单章工作设计不能悄悄变为长期规则 |
| [实际原章与检索](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L135)、[交付原件](../../../apps/novel_application/lib/novel_application/agent_tools.ex#L539)、[人物选段](../../../apps/novel_domain/lib/novel_domain/character_passage.ex#L46) | 可以按需回读句子、对白、角色与原稿，区分历史稿和当前正文 | 原章可以供参照。未见独立样本库、偏好归并、全层级反馈管理和跨卷风格自动一致性已完整接通。角色说过一次，不能据此强制重复 |

**任务归属。** [G5](../../../tasks/slices/VS-00G-fact-inventory-run.md#writing-requirements-delivery)承接本书写作要求，资料分工及三项工具指令已定稿，实施待办。[B55](../../../tasks/slices/B55-style-objects-and-consumption.md#作品风格的适配边界)仍按实际编辑、启停、版本对比、撤回和消费缺口触发。[B97](../../../tasks/slices/B97-author-creative-assets.md)管跨书授权，[B98](../../../tasks/slices/B98-work-reference-library.md)管本书参考。[B92](../../../tasks/slices/B92-creative-capability-effectiveness-audit/preparation.md#L53)保留实际风格延续与视角变更未证的边界。以上任务均不能用一次规则提案替代。

<a id="writing-items"></a>

## 3. 35 项资料与创作判断的落地范围

[定稿原文见领域模型 23 §23](../domain/23-style-and-author-intent.md#writing-implementation-scope)。第 1 节记录实际创作场景，第 2 节对照当时实现，下文保留方案选择及两稿推演。

<a id="writing-use"></a>

## 4. 建立、改口、冲突与后续使用

### 4.1 选择维护方式

| 方案 | 好处 | 会影响的作者操作 |
|---|---|---|
| A．集中在一份全书风格说明 | 启动容易，能快速了解基调 | 本章例外、撤回一项与样本停用会牵连整篇。作品大了很难说清哪条仍有效 |
| B．每个维度都单独录入和追踪 | 能逐项查找 | 需要先拆解大量尚未形成的偏好。每次改稿可能带来额外登记。容易把形式指标当成文学结果 |
| **C．沿已有资料分层维护，主创按场景使用（作者已确认）** | 当前意图可直接落笔，全书规则可分别取舍，样本可沿出处回看。只在有独立需求时补定位、版本与恢复 | 首次比较可能多读几段正文。要靠真实任务验证模型能否找到对的例子、保住好句、限制作用范围，并在下一章恢复常态 |

### 4.2 哪些要求这一次用掉，哪些要留到下一次

[分层使用与改口的定稿](../domain/23-style-and-author-intent.md#writing-implementation-scope)见 §23.7。先筛当前对象、有效版本与适用范围，再处理优先级。作者明确的一次例外限于所指场景。

**Hook 的作用。** 沿[创作全程 Hook 的已定定位](../domain/25-maintenance-hooks.md#hook-lifecycle)，本次建议先用真实案例核四个时机。写前让主创拿准本稿和明确要求，取材时补到作者指定的相关原句，交稿时核改对位置并留下好句，写入或改口后核下一场是否仍用对当前范围。已有能力足够就直接沿用，按需触发。具体触发仍待验证。[世界规则分项取得 D](../domain/25-maintenance-hooks.md#world-rule-hook)只确认了世界规则的后台职责，未授权风格自动提炼、写成长期偏好或跨书使用。若样本需独立治理，沿 B55 先核真实使用和授权。

<a id="writing-proof"></a>

## 5. 用两稿判断约束有没有真正落到书里

借[第 70 章母子重逢](../../../tasks/slices/VS00D-G-GAP-RECONCILIATION.md#L4604)的攥袖口意象作虚构对照。下面的碗、台词和两个版本均为本次试写，不是该章原文，也不改动项目中的作品。

假设全书偏爱白描。作者限定“这场让孩子的委屈留在动作里，别让一句原谅就把母子间的事解决了”。

> 乌氏掰了半张饼递过去。
>
> 孩子一手端着碗，一手攥着她的袖口。
>
> “松一松。”她抖了抖袖子。
>
> 他把碗搁在地上，腾出那只手接了饼。

若作者随后说“最后那个动作别动。这一处让我进到乌氏心里一下”，第二稿保留以上原句，仅在末尾加一句。

> 乌氏这才觉出，自己那句“松一松”，说得多容易。

这里是母亲的领会。孩子究竟原谅了没有仍然开放。作者允许这一处写母亲的内心，仍然可以要求孩子的感受留在动作里。下一场无须重复“攥袖口”，也不用把全书改作内心独白。若另有明确要求禁止写乌氏的内心，才需核这次是否有意破例。

同样，评估灰上画线可以比较两次动作的后果。若每次都停下来重新分格复述线索，主创可以尝试让其中一场直接去查。若两人惯常把消息都写给对方，这次她用火钳把一个名字抹去，重复动作反而让人意识到有事瞒着。后一种是新构想，不能当成前文已经发生的事，也不自动认定她背叛了同伴。

**核定效果。** 先查真实作者委托与所指版本，分清哪些材料实际进入创作请求和哪些另行取证。核成稿是否改准、应保留的原句是否仍在、伏笔和人物所知有没有被意外改写。再看下一场及新会话中局部例外是否退出、长期取舍是否仍在。没有实际反馈时只能给主创读法。完整的应用验收由 [G5](../../../tasks/slices/VS-00G-fact-inventory-run.md#writing-requirements-delivery)另行完成，[09H、11C、11D 具体指令](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#writing-rule-instructions)已整体定稿。

# Novel Element Field Priority

> 状态：v3 体系领域层 · 当前权威（领域细节）。归 v3 治理、服从 v3 原则（见 `docs/design/README.md`「整合原则：以 v3 为主体，吸取 v2」）；标题/历史中的 v2 仅为来源标记。
>
> 与 `08-novel-element-model.md` 关系：`08`（主链小说要素模型）是上游；本文的字段优先级/对象落位是其领域细节层，后续可考虑上提合并入 `08`（见整合台账 Step C）。
>
> 角色：把“小说要素全集”转译为 v2 Domain 的结构化优先级、对象落位和字段治理规则。
>
> 目标：定义哪些小说要素必须结构化管理，哪些适合半结构化，哪些应暂留文档层；同时明确这些要素应落到 `work / asset / continuity / style / artifact / document memory` 中的哪一层，避免把全部清单一次性塞进 schema。

---

## 1. 文档定位

本文回答 8 个问题：

1. 小说要素清单如何进入 v2，而不是变成超大表单
2. 哪些字段必须结构化，哪些只需要半结构化
3. 哪些内容应该保留为文档层或自由笔记
4. 要素应映射到哪些 Domain object
5. 字段是否进入 authoritative state 由什么决定
6. 要素如何影响 context assembly、quality gate、approval 和 experience
7. UI 后续应该如何呈现这些要素，而不是强迫用户一次性填写
8. 哪些字段暂时不冻结最终 schema

本文不负责：

- 每个对象的最终数据库表结构
- 字段类型全集
- UI 表单布局
- 自动抽取算法

本文只冻结字段优先级和落位原则。

---

## 2. 设计原则

### 2.1 清单不是表单

按[资料模型的落地范围与工具粒度](../00-vision-and-engineering-roadmap.md#literary-knowledge-scope)判断下文各项的实际用途。小说要素清单界定建模视野，作者和主创均无须逐项填报。必须稳定维护的对象优先保留身份、出处、版本、范围与必要关系。对象中的文学内容仍可用自然语言表达。能从已有原件回答的，不因列入本表就另存一份。详见[35–41 逐项复核](../notes/2026-12-27-authoring-value-review.md#data-review)。

系统应允许：

- 对话中逐步补全
- 从正文和纲要中抽取候选
- 由 maintenance hook 草拟
- 由 adoption 进入权威层
- 暂时留在文档或笔记中

### 2.2 先分层，再定字段

任何要素进入 schema 前，先判断它属于：

- 主结构对象
- 资产对象
- 连续性对象
- 风格 / 作者意志对象
- 质量 / 运营策略
- 经验规则
- 文档层材料

### 2.3 必须结构化不等于必须人工填写

“必须结构化”表示系统长期运行需要稳定对象，不表示用户必须先填完。

例如：

- 角色可以从创作中逐步建立
- 伏笔可以由 hook 扫描后进入 pending adoption
- 事件可以从章节维护中提炼

### 2.4 字段可增长，但语义不能混

v2 采用 additive-first。

可以新增字段，但不能把不同语义混在一个字段里：

- 人物长期设定不等于当前状态
- 章节摘要不等于章节正文
- 作者偏好不等于某次 brief
- 爽点模板不等于具体章节爽点

---

## 3. 三层优先级

### 3.1 第一优先级：必须结构化

必须结构化的要素满足至少一个条件：

- 后续生成必须稳定引用
- 会参与一致性检查
- 会进入 authority / adoption / revision
- 会被 long-run resume 依赖
- 会影响阅读投影或维护 hook

默认包括：

- 书籍基础信息
- 角色实体
- 地点实体
- 势力 / 组织实体
- 卷实体
- 章节实体
- 伏笔实体
- 事件实体
- 状态实体
- 连续性规则

### 3.2 第二优先级：建议半结构化

半结构化要素满足：

- 需要被检索和复用
- 需要影响 prompt / validator / quality gate
- 但不适合立即拆成强 schema

默认包括：

- 主题表达
- 卖点设计
- 爽点模板
- 节奏模板
- 情感推进模板
- 决策日志
- 网文运营策略
- 章节功能说明

### 3.3 第三优先级：暂留文档层

文档层要素满足：

- 自由度高
- 变化频繁
- 主要供作者思考
- 不宜直接进入 authoritative state

默认包括：

- 风格偏好长文说明
- 灵感碎片
- 竞品笔记
- 作者自由思考
- 大段世界观散文
- 未整理脑洞

---

## 4. 要素到对象的总映射

### 4.1 work

承载作品根信息。

适合结构化：

- 书名
- 副标题
- 一句话卖点
- 核心标签
- 题材大类
- 子题材
- 目标平台
- 目标读者
- 目标字数
- 预计卷数
- 更新频率
- 商业定位
- 核心差异点

不建议直接塞入 work：

- 所有竞品笔记
- 所有主题长文
- 所有人物完整档案
- 所有章节设计

这些应通过 refs 或文档层连接。

### 4.2 writing_preferences / style objects

承载“怎么写”。

适合结构化或半结构化：

- 情绪底色
- 叙述距离
- 爽文 / 剧情文倾向
- 热血 / 压抑倾向
- 群像 / 主角独秀倾向
- 章节尾 hook 偏好
- 对话与描写比例偏好
- 禁区与边界
- 作者不想表达的问题

注意：

- 风格偏好长文说明可保留在 document memory
- 被多次验证的偏好可由 Experience Engine 提议转成 `writing_preferences`

**位置与设计字段的最新边界（2026-12-09）**：按 [VS-00J《作品结构位置与创作资产》](../contracts/VS-00J-volume-structure-and-blueprint-contract-pack.md)，真实空 slot 是结构位置而非大纲/章纲/scene_plans 条目。原设计字段及独立规划节点 ID 保留在其 owner 上，随实际内容对象移动；规划条目不自动物化位置或场。仅在作者明确需要位置设计约束时真实绑定该 slot/明确顺序，不擅自把已有对象设计迁成位置设计，不预建一套空位置设计字段。

### 4.3 main_outline

承载整书级主线骨架。

适合结构化：

- 主线目标
- 主线敌人
- 主线悬念
- 主线任务链
- 主线推进节点
- 主线转折节点
- 主线高潮节点
- 主线回收节点
- 主线真相揭示顺序
- 终局收束点

适合半结构化：

- 主线误导信息
- 大悬念设计说明
- 主题与结局情绪的连接说明

**现统一 Agent 的承载评审候选（2026-12-09，B93 CP0 待核定）**：承接上述 `main_outline` 领域职责与 08 §5.1.1。主线推进/转折/回收与结局意向按 E08 和上述原字段组织，不复制作品根元信息、人物、世界规则或全部章纲。现 `works.main_goal` 等已有权威字段若与原主线目标同义，沿用其权威引用，不在另一处再写一份相同目标。当前源码未发现 `main_outline` 独立持久实现；`works.planning_direction` 是既有承载 map，且 `planning_mission` 已有原使命语义，二者不能混称大纲。首选评审方案是在仅需一份当前整书规划、无独立并行版本/生命周期需求时，复用该现有承载中的明确、有限的 `main_outline` 语义槽和 Work 已有 revision；保留使命原义，按原字段白名单归一，不将章/场及全部要素深度内嵌到 Work。若真实数据或独立版本/引用消费者证实该载体不足，再兑现原 `main_outline` 对象的独立持久化，而不是新建同义大纲模型。该选择不冻结键名、字段全集、基线口径或迁移；历史值及空字段不自动改为正式大纲。核实际数据、生产者及作者/模型消费链后由 B93 收敛最小字段，不恢复已退役 parser/流程。卷纲及章场原承载见 §4.4、§4.5 和对应既有契约。

**B93 CP0 首批字段与承载评审方案（2026-12-09，待作者确认）**

本轮建议明确复用 `works.planning_direction["main_outline"]` 存放一份当前整书主线设计（无新表/列）；这是原 `main_outline` 领域对象的物理承载方案，不把它降格成作品概况或恢复旧规划使命。历史候选及版本回查沿 Interaction/采纳记录，不另建版本台账。保留现 `planning_mission` 及其他已有数据的原义，按当前键做局部写入；现主线目标、前提、主题、人物、规则仍由各自既有 owner 持有，不复制到新槽。若真实数据/消费者证实独立多版本生命周期或现承载不足，再评审原 main_outline 独立物化，不预先建表。

| 首批建议键 | 持久形态 | 承接原 §4.3/E08 语义 |
|---|---|---|
| synopsis | 非空文本 | 主线故事走向、主要任务链/演进；不复制作品根字段 |
| core_conflict | 非空文本 | 核心对抗、阻力、赌注、悬念；不强制存在单一反派 |
| plot_points | 有序对象数组，每项 `{id, content}` | 推进、转折、高潮、回收等独立规划节点；顺序是设计组织，不是章号或既成故事时间 |
| revelation_order | 有序对象数组，每项 `{id, content}` | 独立的真相/悬念/误导揭示规划条目 |
| ending | 非空文本 | 终局及情绪、主题收束，未定时缺席 |

五键按需使用，至少一项实际设计即可；不强制完整大纲。身份原则承接 [08 §5.1.1](../08-novel-element-model.md#511-大纲作品结构与三态2026-12-09-作者同意承接原设计)、21 §4/§11、B25/B30 与 VS-00M R07/B94。整书规划为现 work 所属单例，`main_outline:<work_id>` 可由真实 Work 身份派生；卷蓝图沿 `volume_blueprint:<volume_id>`，章设计沿稳定 `chapter:<chapter_id>`（材料类型区分设计与正文）。普通字段以所属对象 ref + 字段键寻址，不各建 ID。凡可独立引用、修订、重排的规划条目（plot_points、revelation_order、原 plan_direction.scene_plans）由 APP 在真实候选提交前分配 UUID，持久形态分别为 plot_point:<id>、revelation:<id>、scene_plan:<id>；scope 为实际作品及所属容器，序位仅由数组顺序派生。scene_plans 保留原 title 及 goal/agendas/emotion/opposition/turn/consequence/reader_learns/protagonist_learns/remains_hidden/surface_topic/hidden_conflict/sensory，新增 id 承担身份，不冒充正式 scene_id。创建候选的拟新身份在采纳前不是 canon，采纳按同一身份物化；未采纳、舍弃、删除或历史退出均不让身份被其他对象复用。修改内容或顺序不换 ID。先复用原 map 承载，不为条目独立身份新增表、关系图或状态中心。

**局部修改及来源**：标量缺失保持原值，非空合法值更新，明确撤销用 null；列表采用 VS-00J 具名领域操作，省略保持原列表，create/update/delete 明确生效，update 可变顺序。禁止用下标、文本相似度、缺项或整数组替换隐式删除，空数组/null 不作为列表删除操作。完整清除以已绑定条目的明确删除操作表达。模型不能写身份分配、来源、采纳状态或版本元数据；已有 ID 只可引用真实材料。当前设计写入版本优先利用同一 owner 内最后一次真实成功采纳的 artifact source_ref（卷蓝图已有该字段，main_outline/plan_direction 增相同含义的应用元数据，核存量不冲突后落定），与实际设计值/身份组成材料版本；记录为最后一次变更来源，不冒认未改变字段都由该候选产生。全部内容被清除时仍保留实际最后变更引用，元数据不代表存在设计；A→B→A 不能让老候选借内容 hash 相同获得新资格。现 Work.revision/事务继续负责行更新，正文变化不改设计来源。老数据没有合法来源或条目 ID 时明确未知，保留原件，不按内容/位置合成历史身份；必要的一次性赋址须先核真实存量和引用影响，按作者授权迁移或当前重新采纳，不重写历史请求及回执。不增加版本台账。卷蓝图十二设计槽及章计划九字段沿原设计，篇幅仅可选意向，不登记篇幅偏差。

**首批存量核定（2026-12-09，本机 72a7810f + 当前 WIP）**：在已运行的常驻开发库、既存 WAL/SHM 上用 mode=ro / query_only 的短只读快照核对字段形状，不创建数据库或副本，不输出作者正文。6 份 work 的 planning_direction 和 4 个 volume 的 blueprint 均为 NULL；33 个 chapter 的 plan_direction 为 29 NULL、3 空对象、1 有四个原设计标量键（character_change/ending_hook/information_release/plot_progress），22 章有非空 summary；未发现旧 main_outline、scene_plans、plot_points、revelation_order 或 source_ref 键。此为当时 dev 快照事实，不代表未读作者库。首批采用既有 map 承载及原字段，零新表/列、零存量批量改写、零旧节点赋址脚本；已有结构化章设计及 summary 按真实原值继续读取，空 map 与 NULL 都表达无相应设计。不存在原采纳来源的旧设计仍是当前真实存量，其历史来源明确 unknown；由稳定 owner + 当前设计值 + 明确缺失来源标记派生合法的当前材料版本，不因来源未知剥夺作者读取、修订已有规划的能力。首次实际设计采纳才写入真实 artifact source_ref；只改 chapter.summary 时，同一事务在 plan_direction 保留/更新该 owner 的来源元数据，未改动设计键不丢失。清空最后设计字段仍保留实际最后变更来源，状态为 absent；不为存量虚构旧来源、旧版本或新的作者裁决。后续若实际发现非空旧列表或其他数据来源，再核定真实影响，不预建兼容转换框架。

### 4.4 volume / arc

> `contracts/VS-00J`（2026-10-22 Frozen）已冻结 `volume -> arc` 与 E14-E17 最小结构化槽（`volumes.blueprint` 键集合、卷身份、卷块产出、开新卷动作）；ADR-0028 为该冻结的决策记录（Proposed）。下方「适合结构化」候选字段中，与 VS-00J 重叠者以 VS-00J 为准；未重叠项仍属设计候选、不是契约。

承载中观结构。

适合结构化：

- 每卷主题
- 每卷主任务
- 每卷主敌人
- 每卷地图
- 每卷核心冲突
- 每卷高潮
- 每卷收束方式
- 每卷钩子
- 单元划分
- 单元目标
- 单元节奏
- 单元爽点
- 单元压迫点
- 单元转折点

这些字段通常是 long-run 的计划来源，需支持 revision 和 approval。

### 4.5 chapter / scene

承载章级和场景级任务。

适合结构化：

- 章节编号
- 章节标题
- 本章功能
- 本章核心事件
- 本章冲突
- 本章爽点
- 本章信息点
- 本章伏笔
- 本章人物推进
- 本章情感推进
- 本章世界观推进
- 本章节奏等级
- 本章结尾钩子
- 本章字数目标
- 本章是否付费点
- 本章是否爆点章

注意：

- 章级设计是计划对象，不等于正文 draft
- 写后事实应通过 maintenance 进入 `chapter_summary / timeline_event / state_snapshot`

### 4.6 character

承载人物长期设定。

适合结构化：

- 姓名
- 性别
- 年龄
- 身份
- 外貌特征
- 性格标签
- 核心欲望
- 核心恐惧
- 明面目标
- 深层目标
- 初始缺陷
- 核心执念
- 价值观
- 行动方式
- 决策风格
- 情绪触发点
- 底线
- 禁忌
- 口头禅或表达习惯
- 成长弧线
- 能力成长路径
- 身份秘密

不应放入 character 的内容：

- 当前所在地点
- 当前伤势
- 当前知道什么
- 当前持有什么装备

这些属于 `state_snapshot`。

#### 4.6.1 人物资料的组织方式（2026-12-27 作者确认方案 C）

以本书中稳定的人物身份关联资料。人物本身的长期塑造按创作需要分维度使用自然语言，允许先有一句设定、以后逐渐形成小传。经历、关系、时点状态、认知和规划各由对应领域管理，可从同一人物查阅。正文中的称呼与正式身份按[既有人物归属规则](../adr/ADR-0040-character-passages-and-drafts.md)区分。某时点的状态按[连续性模型](22-continuity-model.md#L246)核实。

**2026-12-27 人物长期资料定稿。** 上列 22 项的归属、扩充及修订分工以[人物长期资料模型](35-character-profile.md)为准。30 项可选资料中，4 项保留结构、18 项按需形成可单独查阅和修订的自然语言资料、8 项随文保留，另保留综合小传并关联两项成长规划。具体存储、工具和界面另行设计，现行读写能力不随本条变更。 [30 项实际落地范围](35-character-profile.md#profile-implementation-scope)已定稿。上述四项中三项沿用已有结构，年龄按需组织参照。其余按 11 项优先取用自然语言、15 项默认由主创判断。

#### 4.6.2 人物成长与弧光的组织方式（2026-12-27 作者确认方案 C）

围绕值得追踪的成长问题，按需组织一个人物的一条或多条发展方向。问题可以只在某段关系或某个阶段成立，也可以贯穿多卷。允许人物暂时没有独立弧光。已有规划时，对照作者当前取舍、预期走向、正文中的关键选择和实际后果。没有预设方向时，可以先从已写出的选择归纳变化，保留其他可能的解释。

以[长期资料](35-character-profile.md#36-一份小传和两项关联规划)看起点，沿[人物经历](36-character-experiences.md#23-有后续影响时关联的内容)查选择和后果，结合[关系](37-character-relationships.md#24-共同经历与关系演变)、[当时的处境](38-character-dynamic-state.md#2-状态资料明细)和[人物所知与读者所见](39-character-knowledge-and-information-gaps.md#2-资料与创作判断)判断变化的意义。同一次选择可关联多个人物或多条发展方向，共用真实出处，分别说明各自的变化和判断范围。

**2026-12-27 人物成长与人物弧光整体定稿。** [人物成长与人物弧光模型](40-character-growth-and-arcs.md)确定 26 项资料与判断、表达方式、主创与后台整理及作者分工、修订和阶段审读原则。能力提升、处境变化、内在选择和读者认识分别核实。[26 项实际落地范围与维护原则](40-character-growth-and-arcs.md#growth-implementation-scope)已定稿，长篇审读与作者取舍沿 [VS-00F](../../../tasks/slices/VS-00F-five-ledgers-three-state.md#growth-implementation-scope)。

### 4.7 relationship

承载人物或势力之间的关系。

适合结构化：

- 亲缘关系
- 师徒关系
- 朋友关系
- 同伴关系
- 对手关系
- 仇敌关系
- 爱情关系
- 暧昧关系
- 利益联盟
- 上下级关系
- 阵营关系
- 隐藏关系

关系变化节点不应只改 relationship 静态字段。

应通过：

```text
timeline_event
  -> state_snapshot
  -> relationship current state
```

**2026-12-27 人物关系定稿（方案 C）。** [人物关系模型](37-character-relationships.md)沿用上述 12 类关系的创作需求。共用有依据的关系事实，分别保留各方的态度、认知及公开说法，按[关键经历](36-character-experiences.md#L74)追踪变化。25 项资料按需使用，关系可以并存，单方感受无需补造对方回应。指定时点的结论沿[连续性模型](22-continuity-model.md#L256)核对。正式关系与模型解读分别处理。[25 项实际落地范围](37-character-relationships.md#relationship-implementation-scope)已定稿，具体承接见 [B99](../../../tasks/slices/B99-character-and-faction-views.md#relationship-scope)。

### 4.8 faction / organization / location

承载势力、组织和地点资产。

适合结构化：

- 势力格局
- 阶级结构
- 社会制度
- 经济结构
- 文化风俗
- 宗教信仰
- 地理格局
- 地点索引
- 地理移动时间
- 势力状态

注意：

- 长期设定属于 asset
- 当前占领、毁灭、封锁、迁移等属于 `state_snapshot / timeline_event`

### 4.9 ability / item / system asset

承载力量、装备、金手指和系统类资产。

适合结构化：

- 境界划分
- 升级条件
- 升级代价
- 力量来源
- 力量上限
- 力量限制
- 力量克制关系
- 稀有资源
- 技能分类
- 装备体系
- 血脉体系
- 天赋体系
- 系统任务机制
- 成就机制
- 掉落机制
- 召唤机制
- 阵法机制
- 法术机制
- 神器机制
- 异能机制
- 身份权限机制
- 死亡机制
- 复活机制
- 时间机制
- 因果机制
- 金手指名称
- 金手指来源
- 金手指形态
- 金手指触发条件
- 金手指代价
- 金手指限制
- 金手指成长路线
- 金手指终极形态

这些字段通常直接参与：

- worldrule
- power_scaling quality gate
- knowledge boundary
- state_snapshot

### 4.10 worldbuilding / worldrule

**2026-12-27 作者确认方案 C。** `worldbuilding` 按需形成世界总览。值得反复使用或单独修订的背景保留为自然语言分项。已有地点、组织、人物、物品、事件等资料通过引用关联。总览可随依据更新，保留作者亲写或已确认的原件。

`worldrule` 独立承载必须遵守的硬规则，结构化组织并保留完整原意。[世界观与世界规则资料模型](41-worldbuilding-and-world-rules.md#3-资料明细)的 38 项资料、表达方式、建立与修订及作者和主创的分工已于 2026-12-27 整体定稿。[38 项落地范围与维护原则](41-worldbuilding-and-world-rules.md#world-implementation-scope)已确认，[分项取得方式 D](../contracts/VS-00M-model-interaction-request-response-contract-pack.md#world-rule-part-selection)已定稿，按需复用[作品变化 Hook](25-maintenance-hooks.md#world-rule-hook)。实施与验收见 [VS-00G G4](../../../tasks/slices/VS-00G-fact-inventory-run.md#worldbuilding-delivery)。

适合结构化：

- 时间背景
- 空间背景
- 历史大事件
- 科技水平
- 修炼体系
- 战斗规则
- 资源体系
- 禁忌规则
- 世界真相
- 世界灾难
- 世界边界
- 世界漏洞
- 世界异常
- 世界运行逻辑

适合半结构化：

- 世界观核心隐喻
- 文化氛围长文
- 设定反差说明

### 4.11 foreshadowing

承载伏笔生命周期。

适合结构化：

- 伏笔编号
- 埋设章节
- 回收章节
- 回收方式
- 延迟回收策略
- 误导线索
- 红鲱鱼
- 伏笔状态
- 关联主线 / 支线
- 关联角色 / 物品 / 世界规则

伏笔对象默认 adoption 敏感。 上述维度的实际分工按[伏笔与悬念 30 项定稿](22-continuity-model.md#foreshadowing-implementation-scope)执行。独立留档保住身份、真实来处和处置。推进、误导与回收效果由主创据文分析，正式回收结论由作者裁决。

### 4.12 timeline_event

承载事件索引与因果链。

适合结构化：

- 故事开始点
- 引爆点
- 中段变轨点
- 终局收束点
- 主线推进节点
- 主线转折节点
- 主线高潮节点
- 主线回收节点
- 支线开始点
- 支线结束点
- 支线与主线连接点
- 关系变化节点
- 关系破裂节点
- 关系修复节点

timeline_event 是“发生了什么”，不是整章摘要。

**2026-12-27 人物经历定稿（方案 C）。** [人物经历模型](36-character-experiences.md)按有依据的共同事件关联各人的经历。允许保留未归并事件的独立经历。4 项基本问题、12 项按需展开的经过与 6 项后续影响分别取用。关系变化可回到关键经历和真实出处，转述、亲历与作者规划的效力各自保留。[22 项实际落地范围](36-character-experiences.md#experience-implementation-scope)已整体定稿，具体存储及验收由原任务核定。 一件事能直接依据原章使用，确需独立查改时按[关键剧情事实 26 项定稿](22-continuity-model.md#plot-implementation-scope)保留，单列资料不要求另建全书事件。

### 4.13 state_snapshot

承载某个锚点的当前有效状态。

适合结构化：

- 人物能力一致
- 人物认知边界
- 人物关系当前态
- 地理移动时间
- 装备持有情况
- 势力状态
- 境界成长
- 伤势恢复
- 伏笔状态
- 死亡与存活状态
- 已公开信息
- 未公开信息
- 仅作者知道的信息
- 仅读者知道的信息
- 仅角色知道的信息
- 禁止提前泄露的信息
- 需要逐步揭示的信息

这些字段是 continuity guard 和 context assembly 的关键输入。

**2026-12-27 人物动态状态定稿（方案 C）。** [人物动态状态模型](38-character-dynamic-state.md)沿 B54 的时点查询方向，把上述 17 项对应到按需取用的 27 项人物资料。区分最后一次有据的情况、依据足以推导的结果和当前仍未确定的部分。普通衔接可在委托内创作，涉及关键事实或有意留白的缺口先核对，确需作者取舍时再询问。[27 项实际落地范围与维护原则](38-character-dynamic-state.md#state-implementation-scope)已定稿，优先依据所写时点的有效事实和变化按需查询、推导，实施与验收沿 [B54](../../../tasks/slices/B54-continuity-time-and-state.md#character-state-scope)。

**2026-12-27 人物认知与信息差定稿（方案 C）。** [人物认知与信息差模型](39-character-knowledge-and-information-gaps.md)承接本节的八项认知与揭示要求。重要信息共用依据，保留各人接触、理解、采信、表达及改变认识的过程，按实际叙述位置对照读者所见。25 项资料和判断按需取用，允许真相未定、人物误信和作者有意留白。[25 项实际落地范围与维护原则](39-character-knowledge-and-information-gaps.md#knowledge-implementation-scope)已定稿，实施与验收沿 [B64](../../../tasks/slices/B64-coordinate-aware-memory-consumption.md#knowledge-scope)。

### 4.14 chapter_summary

承载章级高密度摘要。

适合结构化或半结构化：

- 本章核心事件
- 本章冲突
- 本章信息点
- 本章人物推进
- 本章情感推进
- 本章世界观推进
- 本章伏笔变化
- 本章结尾状态

chapter_summary 不应直接内嵌在 chapter 中，而是独立连续性 / memory 对象。

### 4.15 document memory

承载高自由度材料。

适合保留：

- 参考竞品
- 灵感碎片
- 作者自由思考
- 风格偏好长文说明
- 竞品笔记
- 主题散文
- 未定稿脑洞

这些可以被检索，但默认不进入 authoritative context。

---

## 5. 要素类别到落位矩阵

| 要素类别 | 推荐落位 | 优先级 | 备注 |
|---|---|---|---|
| 项目基础信息 | `work` | 必须结构化 | 作品根 scope |
| 题材与定位 | `work` / `writing_preferences` | 必须结构化或半结构化 | 定位变更通常需 approval |
| 主题与表达 | `writing_preferences` / document memory | 半结构化 | 主题结论可进结局规划 |
| 核心卖点 | `work` / semi-structured artifact | 半结构化 | 可影响 quality gate |
| 故事基本盘 | `main_outline` | 必须结构化 | 主线级 adoption 敏感 |
| 主角要素 | `character` / `state_snapshot` | 必须结构化 | 长期设定与当前状态分离 |
| 配角与反派 | `character` / `relationship` | 必须结构化 | 可牺牲性等需 approval policy |
| 人物关系 | `relationship` / `timeline_event` | 必须结构化 | 变化用事件表达 |
| 世界观要素 | `worldbuilding` / `worldrule` | 必须结构化或半结构化 | 硬规则必须结构化 |
| 力量与金手指 | `ability` / `item` / `worldrule` | 必须结构化 | 参与战力和规则检查 |
| 剧情结构 | `main_outline` / `arc` | 必须结构化 | 支线可作为 arc 或 outline branch |
| 卷、单元、章节 | `volume` / `arc` / `chapter` / `scene` | 必须结构化 | long-run 计划来源 |
| 冲突 / 伏笔 / 爽点 / 情感 / 节奏 | mixed | 必须结构化或半结构化 | 伏笔必须结构化，爽点模板半结构化 |
| 网文特有要素 | strategy artifact / quality gate | 半结构化 | 关键节点可落 chapter 字段 |
| 一致性与信息管理 | `state_snapshot` / `worldrule` | 必须结构化 | continuity guard 输入 |
| 执行与质量评估 | registry / quality finding / audit | 半结构化 | 不直接进入故事对象 |
| 结局层 | `main_outline` / ending artifact | 必须结构化或半结构化 | 高 approval 敏感 |

---

## 6. 结构化判定规则

某个字段是否必须结构化，按以下规则判断。

### 6.1 需要一致性检查

凡是会被检查“前后是否矛盾”的字段，倾向结构化。

例如：

- 人物能力
- 装备持有
- 存活状态
- 伏笔状态
- 角色认知边界

### 6.2 会影响后续生成

凡是后续 executor 必须稳定读取的字段，倾向结构化。

例如：

- 当前卷目标
- 章节功能
- 主角核心欲望
- 世界硬规则
- 金手指限制

### 6.3 会改变 canon

凡是采纳后会成为 canon 的字段，倾向结构化并带 revision。

例如：

- 主线目标
- 反派结局
- 世界真相
- 角色死亡
- 结局方向

### 6.4 只是表达倾向

表达倾向适合半结构化。

例如：

- 偏热血还是偏压抑
- 爽文还是剧情文
- 风格卖点
- 话题性卖点

### 6.5 只是探索材料

探索材料适合 document memory。

例如：

- 竞品分析长文
- 灵感碎片
- 作者自由思考
- 未整理设定脑洞

---

## 7. Adoption 与 Approval

字段落位也决定 adoption / approval 策略。

默认高 approval 敏感：

- 作品定位
- 主角核心设定
- 反派核心设定
- 主线目标
- 卷纲定稿
- 关键章节细纲
- 角色死亡 / 背叛 / 黑化
- 世界硬规则
- 结局方向

默认 adoption 敏感：

- main_outline
- volume / arc plan
- chapter / scene plan
- character canonical profile
- worldrule
- foreshadowing
- state_snapshot
- timeline_event
- chapter_summary

默认低风险：

- 临时 brainstorm
- 多候选卖点
- 章节标题候选
- 不改变事实的润色说明

---

## 8. 与 Context Assembly 的关系

不同层级要素进入上下文的方式不同。

默认优先级：

1. 当前任务 brief
2. 当前 anchor 的结构对象
3. 当前 authoritative continuity
4. 当前 authoritative style / preferences
5. relevant semi-structured strategy
6. summaries
7. 必要原文片段
8. document memory 中的相关材料

禁止默认做法：

- 把整个要素清单塞进 prompt
- 把所有竞品笔记塞进 prompt
- 把未采纳设定当成 canon
- 把灵感碎片默认作为执行约束

---

## 9. 与 Quality Gates 的关系

字段落位决定 quality gate 可检查什么。

示例：

- `worldrule` 支撑设定冲突检查
- `character` + `state_snapshot` 支撑人物逻辑检查
- `foreshadowing` 支撑伏笔检查
- `ability` / `worldrule` 支撑战力膨胀检查
- `chapter` 中的付费点 / 爆点字段支撑网文留存检查
- `state_snapshot` 中的信息边界支撑 knowledge boundary 检查

质量门不能依赖自由文本“自觉记得”。

---

## 10. 与 Experience Engine 的关系

半结构化要素是经验引擎的重要候选来源。

例如：

- 作者反复保留的章节尾 hook 可成为 hook 经验
- 作者反复删除的套路可成为高频错误清单
- 被采纳的爽点结构可成为爽点经验
- 多次成功的节奏配置可成为节奏模板

但经验要进入长期偏好或策略，仍需走 experience artifact -> review / adoption -> experience rule。

---

## 11. UI 呈现原则

> 冻结口径：本文冻结首批结构面板对象与字段优先级；L1-L4 渐进披露与 UI 不得自造 schema 的边界由 `../ui/43-structure-panel.md` §3-§6 消费。

UI 不应把本文变成一个巨型信息录入页。

推荐呈现：

- 建立期只展示最小 work / positioning / protagonist / main conflict
- 规划期逐步展开 volume / arc / chapter
- 产出期重点展示当前 chapter / scene / brief / continuity warnings
- 维护期展示 pending maintenance artifacts
- 阅读与修订期展示 accepted 内容和可回刷对象

结构面板可以有完整字段，但默认折叠。

---

## 12. 本文冻结的硬骨

> 冻结口径：本节硬骨中的 UI 前阻塞部分已在本文收口，并由 `../ui/43-structure-panel.md` §3-§6 作为结构面板实现边界。

本文正式冻结以下字段优先级硬骨：

1. 小说要素清单是建模视野，不是一次性填写表单
2. 要素分为必须结构化、建议半结构化、暂留文档层三类
3. 必须结构化的要素默认包括 work、character、location、faction / organization、volume、chapter、foreshadowing、timeline_event、state_snapshot、worldrule
4. 半结构化要素默认包括主题表达、卖点设计、爽点模板、节奏模板、情感推进模板、决策日志、网文运营策略
5. 文档层默认承载风格长文、灵感碎片、竞品笔记和作者自由思考
6. 长期设定、当前状态、章节摘要、正文 draft、经验规则必须分层，不能混写
7. 字段是否进入 authoritative state 必须受 adoption / approval / revision 约束

---

## 13. 下一步

后续应细化：

1. 必须结构化对象的最小字段 schema
2. 半结构化 strategy artifact 的类型集合
3. document memory 的 source metadata 和 retrieval policy
4. UI 结构面板的字段分组与渐进披露规则

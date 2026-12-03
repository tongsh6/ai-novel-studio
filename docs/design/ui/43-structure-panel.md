# 43 Structure Panel

> 状态：草案
>
> 角色：定义侧边（或底部）隐藏式结构面板的数据加载、渐进披露层级与交互边界。

---

## 1. 语义来源

结构面板的内容及优先级规则直接投影自：

- `../domain/21-novel-object-model.md`：核心小说对象模型。
- `../domain/22-continuity-model.md`：连贯性模型（Foreshadowing 等）。
- `../domain/34-novel-element-field-priority.md`：元素字段呈现优先级与结构面板 L1-L4 渐进披露。
- `../07-workbench-ui-contract.md` §2 / §8：UI 不直接写 authoritative state；候选、选择和采纳边界由主链裁决。
- `../contracts/VS-04-adoption-boundary-contract-pack.md`：pending / accepted / projection stale 的边界。

---

## 2. 不负责范围

- 不改变任何 Authoritative 数据的读取与写入流程。
- 不负责对未冻结的子类型（如 timeline_event）自造枚举或校验逻辑。

---

## 3. 面板核心心智

- **非默认视觉焦点**：作为对话舱的“副驾面板”或“资料档案柜”，需要时呼出，不需要时安静收起。
- **不是巨型表单**：面板用于阅读、导航和辅助决策，**坚决不能**设计为所有字段平铺开的一次性巨型表单。
- **事实浏览与作者操作**：面板区分 Authoritative / Accepted 与 Pending adoption；作者可发起可见创作目标或执行服务端开放的正式作者动作，UI 不直接越过事务和授权边界写数据库。

**U3 档案操作裁决（2026-12-02）**：以 [07 §2.5](../07-workbench-ui-contract.md#25-统一主-agent-产品交互2026-12-02作者确认-u3) 为准。查看和定位是只读；引用是材料来源；修改必须有明确作者意图及实际授权。档案可提供便捷的创作目标入口，但不强制生成计划、专业角色、固定流程或新 run；应可见地表达将做什么及目标对象，含隐式意图的操作回到现有输入区准备可编辑请求，保留未发送作者输入。确定性采纳、确认及合法维护动作仍可直接操作，保留既有回执、版本、权限与事务。不为点击而伪造作者消息；不在档案内建立 Agent 控制台。审读/盘点是否独立辅助能力按真实效果与消费者核定，不能仅因旧 profile 存在而保留。

## 4. 渐进披露层级

结构面板的展开与导航必须遵循以下 L1-L4 层级：

### 4.1 L1 概览 (Overview)
- **UI 呈现**：面板的首页或默认闭合状态下的红点提示。
- **内容**：
  - 当前 Work / Volume / Chapter 的大纲摘要。
  - Long-run 执行情况摘要。
  - 全局风险（Risk / Quality Finding）总数及最高等级摘要。
  - 待采纳（Pending Adoption）产物的计数。

### 4.2 L2 列表 (List/Tree)
- **UI 呈现**：点击某个分类进入的二级目录视图。
- **内容**：
  - Volumes & Chapters 树状结构。
  - Characters (角色简表) 列表。
  - Foreshadowings (伏笔) / Worldrules (世界观设定) 列表。
  - 具体的 Quality Findings 列表。

### 4.3 L3 详情 (Detail)
- **UI 呈现**：选中 L2 中的某项对象后展示的内容卡片。
- **内容**：
  - 单对象的字段内容（遵循 `../domain/34-novel-element-field-priority.md` 过滤显示核心字段）。
  - Source refs、修订版本 (Revision)。
  - 若为暂态，显示 Adoption status。
  - 关联的 Findings / Warnings。

### 4.4 L4 审计与溯源 (Audit / Lineage)
- **UI 呈现**：深层详情下的折叠项或“查看来源”操作。
- **内容**：
  - `source_revision_refs`。
  - Approval records 审计日志。
  - Experience evidence。
  - Debug trace refs（仅限需要深挖时，绝不作为首屏展示）。

---

## 5. 首批支持查看的对象模块

首批结构面板建议提供以下模块的访问入口：
1. **Work 概览**（立项设定、主题、大纲）
2. **Volume / Chapter 树**（卷章目录管理）
3. **Character 简表**（角色卡片）
4. **Foreshadowing 列表**（伏笔追踪）
5. **Timeline / State snapshot**（时间线及快照 —— 暂定为只读或标签展示，不可自造枚举）
6. **Style / Writing preferences**（风格及排版偏好）
7. **Long-run tasks**（长跑任务监控台，如批量推演）
8. **Experience 经验沉淀**（只读证据、待审经验草稿、已启用经验规则）
9. **Ledgers 五本账 → 用户可见名「脉络」**（ADR-0026 / VS-00F 扩员：弧光/冲突/信息/情绪曲线/承诺账的进度态视图与审读报告；只读+修订走 correction intent，遵守本文件 §3/§4/§6 边界；落地排 VS-00F CP4）

### 5.0.0 全书规划的展示归属（2026-07-29 用户拍板）

全书规划三字段（`target_length` / `planned_volumes` / `serial_form`，VS-00G §2.4）是
works 立项字段，**权威展示位在「概览 → 立项设定」卡**（与 premise/theme/main_goal 同
批同源），采纳全书规划建议后在此看到回写值。

「大纲与结构」tab 顶部**只放进度摘要行**（不复制字段本体，遵守「进度态只放摘要」原则）：

```text
全书规划：目标 300,000 字 · 当前 18,135 字（6%）｜计划 3 卷 · 当前 1 卷｜连载
```

该摘要的口径与**收官守则注入 prompt 同源**（契约 §2.4「当前 N/M 章，全书 P%」）——
作者看到的进度百分比，就是系统判断能否收官、R7 提前收官规则是否开火所用的同一个数；
把它与章节列表并排，作者自己即可看出「第 12 章叫『第一卷终局』而进度只有 6%」这类
偏差，不必等审读报告（M4 狗粮实证病例）。

目标体量与卷数皆未立时，该行显示缺口提示而非留空——「不知道要写多长」正是收官循环
与题材漂移的结构缺口，诚实暴露优于静默。

### 5.0.1 模块 9「脉络」命名与整合决定（2026-07-21 用户拍板）

内部契约名（LedgerEntry / ledgers / reconciliation_report，`contracts/VS-00F`）不变；用户可见文案按创作语境命名（40 §3.1"内部枚举不暴露"）：

| 内部概念 | 用户可见名 |
|---|---|
| ledgers 模块（tab） | **脉络** |
| 五本账 arc/conflict/promise/information/emotion_curve | 角色弧光 / 主线冲突 / 题材承诺 / 信息与伏笔 / 情绪曲线 |
| reconciliation report / 全量对账 | **审读报告** / **发起全书审读** |
| ON_TRACK / STALLED | 延续中 / 停滞 |
| LEAKED | 提前泄底 |
| BROKEN（承诺） | 失守 |
| ACTIVE / DORMANT | 推进中 / 搁置 |
| MATCHED / DEVIATED / UNPLANNED | 相符 / 偏离 / 计划外 |
| 四处置 revise_design/revise_prose/accept_drift/dismiss | 修订设定 / 修订正文 / 接受走向 / 标记误报 |

`protagonist_undermaterialized` 是 `revise_design` 的**引导物化变体**：卡片不显示泛化的
「修订设定」，而显示主动作 **「发起盘点」**。点击时必须把当前
`report_id + finding_index + finding_rule` 绑定到 `start_fact_inventory`；服务端反查活跃报告
与真实规则、记录既有 `revise_design` 处置后，启动现有 `fact_inventory_v1`。它不是第五种处置，
也不是前端代发一条泛化聊天 prompt。其它三项仍作为次级选择保留。

普通修订的已提交裁决显示在原会话的「修订回执」。每项显示被裁决的偏离及修订类型，作者可点「准备修订」，在主输入区编辑、解除来源或发送。已有草稿时保留原输入并告知如何回到该回执。未裁决计数只统计活跃报告。参见 07 §2.5 U3-B3。

整合红线（防加法式冗余，2026-07-21 用户原则）：审读摘要行并入**概览** L1（跳转脉络页）；脉络页内"信息与伏笔/角色弧光"只放进度态+跳转，**不复制**伏笔/角色 tab 的对象列表；待处置计数与收起态 rail 的待采纳同一视觉语言；普通审读项的修订意图按 07 §2.5 进入当前输入区，正文质量卡保留其专用动作；"发起全书审读"走各 tab 底部动作条既有范式。另一条同批修复：对话区会话内容限最大列宽（面板收起时不允许左右消息贴满全宽拉开）。

桌面工作台的作品档案收起态 rail 基准宽度为 **128px**，只保留“档案图标 + 档案短标签 + 待采纳数字 badge”；会话历史移到顶栏作品上下文入口，避免把对话历史与作品对象混成同一信息架构。展开面板仍为 **500px**。该宽度不得通过压缩正文阅读行宽获得，1280×800 基准窗口下必须保留主对话区的 880px 操作宽度。

原型：`novel-studio.pen → 43§5-9-threads-panel (uyZGw)`。

2026-06-17 实现状态：`AU12-work-profile-overview` 已补 Work 概览 CP1，只读展示 works 表中的立项字段（题材、核心卖点、目标读者、基调、状态、修订号），证据 `artifacts/slice-verify/au12-work-profile-overview-tauri/summary.json`。主题/大纲整合、采纳产物类立项要素和从概览发起 correction 修订仍属后续 checkpoint。

### 5.0.2 角色身份归并入口（2026-08-10 用户拍板，AU12）

`name` 不是身份主键：同名可能是同一人重复登记、别名/化名或改名，也可能是真重名——
只能由作者裁决，产品**不得按 name 静默合并**。归并入口按拍板放在**档案侧**（同名
确认卡内嵌"并入既有行"选项另行拍板）：

- **入口**：角色 tab 选中一行后，详情面板动作区出现「并入其他角色…」。
- **弹窗**（Radix Dialog，复用导出弹窗的 token 体系）：
  1. 目标选择——列出同作品其余已确认角色，**同名行置顶**（这正是最常见的
     归并场景：拦截层落地前的存量重复行）；
  2. 主名单选——「保留『目标名』」（别名情形，默认）或「改用『当前名』」
     （改名情形：换主名，旧主名转为别名）；
  3. 后果预览——明说哪一行保留、被并入行的称呼将记为别名、
     **此操作只整理档案，不修改任何正文**（历史正文与章摘要按人名文本引用，
     由别名匹配接住）。
- **后果语义**：被并入行置 `SUPERSEDED`（保审计痕，档案读端口自动隐藏）；
  弧光账条目归一（吸收/改挂），不产生悬空引用。
- 消歧（真重名不合并）依赖既有 `role`/`summary` 字段在列表与弹窗中的展示，
  不新增消歧字段。

真重名两行并存是合法终态——弹窗必须让作者能看着 summary 辨认后**取消**，
取消不产生任何写入。

### 5.0.3 本章使命的裁决面（2026-08-22 用户拍板，WR01b）

写前推理层（VS-00E §16）产出的「本章使命」落在章计划上（`plan_direction.chapter_mission`），
裁决入口按拍板放在**大纲与结构 tab 逐章**，与「暂定设定」同款心智（系统可写暂定、
转正只经作者动作），不做候选卡、不经采纳边界：

- **展示**：每章卡片在摘要之下显示使命块——状态徽标（【暂定】/【已确认】/【作者改写】）、
  一句使命、「必须推进 / 不得」条目（模型版条目附依据文本）。无使命的章不显示该块。
- **动作**（文案与暂定设定的「确认/否决」区分）：
  - 【暂定】：`确认使命` / `改写使命` / `作废使命`；
  - 【已确认】【作者改写】：`改写使命` / `作废使命`。
- **改写**：就地编辑（一句使命 + 必须推进多行 + 不得多行）→「保存改写」/「取消」；保存即
  `AUTHOR_EDITED`。
- **后果语义**：作者版在场时下次写这章**不再让模型推**、不被覆盖；作废后下次写作重新推导。
  使命是设计态，不进作品事实、不进记忆与账本。
- 数据来源：`get_toc` 投影已带 `plan_direction`；动作走 `author_action`（ADR-0024 S8），
  成功后面板重读 TOC（真实读端口，非本地拼装）。

### 5.0.4 工作级规划使命的裁决面（2026-08-24 用户拍板，WR01c）

「大纲与结构」tab 顶部（骨架进度行之前）渲染**工作级规划使命块**（`get_toc` 顶层
`planning_direction.planning_mission`）：徽标（【暂定】/【已确认】/【作者改写】）+ 一句使命 +
必须推进/不得逐条（带依据标签）+ 三动作（确认/改写/作废，`*_planning_mission` author_action，
work 级 payload 无 ref）。改写为就地三 textarea 编辑，语义与 §5.0.3 章使命块完全同构——
一个管「这一章怎么写」，一个管「接下来规划什么」。确认/改写后下轮规划 0 调用直取作者版；
作废后下轮重新推导。契约：VS-00E §16.10 / ADR-0024 S9。

### 5.0.5 场次计划的只读可见（2026-10-22，B11C）

场级执行结构（`plan_direction.scene_plans`：NEM04 三槽 + B11C 场级结构八槽）在「大纲与
结构」tab 逐章可见，用于写前核对「这一章分几场、每场要发生什么、信息怎么放」：

- **位置与数据来源**：章卡片摘要与「本章使命」块之后渲染只读「场次计划（N 场）」块。
  数据来自 `get_toc` 章节投影的 `plan_direction.scene_plans`（既有读端口，`get_toc` 已带
  `plan_direction`）；前端不新增网络请求、不本地拼装版本号，成功与否以真实 TOC 读为准。
- **信息层级（L3 详情内嵌）**：块标题「场次计划（N 场）」→ 每场「1. 场名」→ 行按**存在**
  字段渲染：基础三槽各自成行（目标 / 议程 / 情绪），场级结构按组收敛为四行——
  因果（阻力、转折、后果）、信息差（读者得知、主角得知、仍隐藏）、对白（表面谈、暗里争）、
  感官。组内只渲染存在的子槽（缺转折就不拼「转折：」），单场约 7 行封顶，靠「只显示存在
  字段」控制密度，不另做折叠交互（YAGNI；折叠留给后续真实需要拉动）。
- **空缺席**：无 `scene_plans`、空数组、或条目缺 title 等不可用数据 → 整块不渲染，不显示
  「暂未规划」占位，不补空串/占位值；只有场名的场次只显示场名——诚实缺席优于静默留白。
- **只读边界**：本块只读展示，不新增 `author_action`，不提供编辑/增删场次。需要调整场次
  计划时按 §3 走对话区修订意图（correction / regeneration），由主链产出新的规划产物。
  场次计划是设计态，不进作品事实、记忆与账本（ADR-0020 I2、VS-00E）。
- **文案**：全部用户可见文案集中在 `frontend/src/lib/copy.ts` 的
  `STRUCTURE_PANEL.scenePlans.*`（块标题 / 场次序号 / 行标签 / 子槽标签 / 连接符）；
  组件不硬编码文案。场次计划归一/格式化抽为 `frontend/src/lib/scenePlanView.ts` 纯函数并单测。
- 原型：`novel-studio.pen → 43§5-structure-panel-expanded (ATnmR)`（沿用展开态档案面板）。

### 5.0.6 卷蓝图的只读可见（2026-10-22，B11A CP4-lite）

卷级蓝图（E14-E17 最小结构化槽，契约 VS-00J §2.1）在「大纲与结构」tab 按卷只读可见，
用于写前核对「这一卷要解决什么冲突、哪些支线启动/推进/收束、高潮与缓冲放在哪里、
引入哪些新人物/新设定/新地图」：

- **数据来源**：`get_toc.volumes[].blueprint`（后端读投影暴露 `volumes.blueprint`
  map 列，nil = 未立蓝图）。既有读端口，前端不新增网络请求、不本地拼装蓝图内容；
  卷蓝图是否在场以真实 TOC 读为准。
- **位置与层级（L3 详情）**：多卷书在卷头（「卷名 · N章」）之后、该卷章列表之前；
  单卷书在该唯一卷带蓝图时于章节列表前渲染同款块。块视觉层级低于章卡片
  （左侧细线 + 次要色，不做卡片边框/底色）。
- **信息密度**：六个可见行封顶——目标冲突 / 弧光阶段 / 地图边界 / 支线（启动、推进、
  收束合并一行）/ 高潮与节奏（高潮章、爽点密度、缓冲章合并一行）/ 新要素（新人物、
  新设定、新地图合并一行）。组内只渲染存在的子槽（缺「收束」就不拼「收束：」），
  不另做折叠交互（YAGNI；折叠留给后续真实需要拉动）。
- **状态徽标**：蓝图三态（【暂定】/【已确认】/【作者改写】）显示在块标题旁，口径与
  §5.0.3/§5.0.4 的使命块一致；未知状态不显示徽标（不把内部枚举值暴露给作者）。
- **空缺席**：`blueprint` 为 nil/缺失、或只有状态/来源等元数据而无任何内容槽时，
  整块不渲染，不显示「暂未规划」占位、不补空串/占位值——诚实缺席优于静默留白。
- **只读边界**：本块只读展示，不新增 `author_action`，不提供卷蓝图编辑/卷改名/开新卷
  入口（这些归 B11A CP3+ 与后续真实动作拉动）。需要调整卷纲时按 §3 走对话区修订意图
  （correction / regeneration），由主链产出新的规划产物并经采纳写入。卷蓝图是设计态，
  不进作品事实、记忆与账本（VS-00J I-VOL-8、ADR-0020 I2）。
- **渐进披露**：L1 概览只保留全书规划进度摘要（§5.0.0），卷蓝图作为 L2 卷章树展开后的
  L3 详情随卷头出现；不复制到概览，不新增独立 tab。
- **文案与实现**：全部用户可见文案集中在 `frontend/src/lib/copy.ts` 的
  `STRUCTURE_PANEL.volumeBlueprint.*`（块标题 / 状态徽标 / 行标签 / 子槽标签 / 连接符）；
  归一与分组抽为 `frontend/src/lib/volumeBlueprintView.ts` 纯函数并单测。
- 原型：`novel-studio.pen → 43§5-structure-panel-expanded (ATnmR)`（沿用展开态档案面板）。

### 5.0.7 规划下一卷（CP3 开新卷动作入口，2026-10-22）

「大纲与结构」tab 提供真实产品入口「规划下一卷」——把 VS-00J §3.2 形态 A 的开新卷动作
接进档案，让作者在已有卷结构上发起下一卷规划，而不是回到对话区手写指令：

- **位置与可见条件**：大纲 tab，全书规划进度摘要（§5.0.0）之后、「已采纳章节计划」卷列表
  之前；**仅当 `get_toc.volumes` 非空**（至少一卷已采纳结构）时渲染。无卷时仍由既有空态
  「规划卷章结构」承担引导，不显示本入口（避免无对象可接续的空动作）。
- **动作语义**：点击 push Channel 事件 `plan_next_volume`（payload `{work_id}`），由服务端
  **机械推导** `volume_scope`（`next_seq`=卷数+1、末卷、`next_chapter_seq`=全书章 seq+1 等）
  并复用既有 user_message/AgentRun 规划链，只产下一卷卷蓝图与该卷开篇章计划。前端不猜范围、
  不本地拼装；本入口只触发规划，**不改任何事实**——候选经既有对话区/采纳管道确认后才写入
  档案（ADR-0019 INV-1 / VS-00J I-VOL-5）。
- **loading 与防重复**：触发中按钮 disabled 且文案切为「正在规划下一卷…」；成功只表示
  服务端已受理并启动 AgentRun，按钮恢复，turn 结果经既有 agent 事件流进入工作台/候选卡，
  面板不新增 turn 状态机；成功后复用既有 TOC 读端口刷新一次（不新增请求通道）。
- **失败诚实显示**：reply 的 `reason`（如 `:no_volume_to_extend` / `:invalid_work`）映射为
  按钮旁的中文诚实说明；未知 reason 收敛为通用失败文案，不把内部原因码暴露给作者。
- **与 45 §4.2 新卷流程的关系**：45 §4.2 的完整流程（先给 2-3 个推进方向候选，再经
  Confirmation Card 收束）中，本 CP 只落地**形态 A 的最小入口**：一个动作触发 +
  `volume_scope` 机械作用域，方向候选/确认/采纳全部沿用既有采纳管道，不做独立卷管理页、
  不新增 artifact 类型或卡型；后续若真实作者反馈需要独立入口，按 ADR 修订（VS-00J §9①）。
- **文案与实现**：文案集中在 `frontend/src/lib/copy.ts` 的
  `STRUCTURE_PANEL.planNextVolume.*`（区块标题/按钮/loading/hint/失败原因映射）；Channel
  helper 为 `frontend/src/lib/socket.ts` 的 `planNextVolume`（单测
  `frontend/src/lib/__tests__/planNextVolume.test.ts`）。
- 原型：`novel-studio.pen → 43§5-structure-panel-expanded (ATnmR)`（沿用展开态档案面板）。

### 5.0.8 记忆治理收口（2026-11-30，移除独立记忆页）

Phase 0 临时独立顶栏「记忆」模式（`MemoryListPage` / `MemoryCreateDialog` / `MemoryDetailDrawer`
及绕过采纳管道的手写创建、直接确认、手动改权重/有效窗入口）已退役，全部受治记忆（governed
memory）的查阅、引用溯源与生命周期治理收口至 `StructurePanel` 的「记忆」tab：

- **位置与操作边界**：`StructurePanel` 新增「记忆」tab（`STRUCTURE_PANEL.tabs.memory`），读取当前
  作品 `GET /api/works/:work_id/memories`，支持关键词搜索与状态筛选（消费 `display_names.json`
  `memory_status` SSOT）。面板不提供旁路手写新建或直接改写内容——新增或修订设定统一走底部
  「发起设定修订」回到对话区生成待采纳候选（§3 / ADR-0019 INV-1）。
- **记忆详情与生命周期治理**：在「记忆」「伏笔」「经验规则」tab 点击「查看详情」均展开统一的
  「记忆详情」块：四维属性（状态/类型/范围/来源类型）经 `authorVisible.ts` `displayName` 展示，
  内部引用前缀标签（`candidate:*` / `candidate_set:*` / `decision:*` 等）自动过滤，时间统一为
  `YYYY-MM-DD HH:mm`；支持锁定/解锁、标记过期、归档（已锁定时禁用终态动作并给出提示），并按需读取
  `GET /api/works/:work_id/memories/:id/references` 展示「版本关系」与「引用记录」。
- 原型：`novel-studio.pen → 43§5-structure-panel-expanded (ATnmR)`。

### 5.1 Experience 模块边界

| 对象 | 面板呈现 | 可操作性 |
| --- | --- | --- |
| `experience_evidence` | 只读证据与来源说明 | 不可直接采纳为长期偏好 |
| `experience_artifact` | 待审经验建议，显示 risk / confidence / source refs | 通过 adoption card 采纳、编辑后采纳或丢弃 |
| `experience_rule` | 已启用 / 已禁用 / 已归档规则列表 | 可发起禁用、归档、supersede 意图；高影响修改需 approval |

Experience 模块不得把 evidence、artifact、rule 混成同一种“偏好”。只有 `experience_rule` 可作为后续上下文候选；evidence / artifact 默认不进入 Executor prompt。

---

## 6. 验收标准约束

1. 字段优先级必须明确引用 `../domain/34-novel-element-field-priority.md`；渐进披露层级见本文 §4。
2. 明确面板的操作边界：只提供查看、跳转、发起意图（correction/adoption），坚决禁止绕过 Agent 直接写权威状态。
3. 视觉上明确区分 authoritative、accepted、tentative、pending adoption 的状态，防误导。
4. 未冻结扩展类型（如 timeline_event 的具体细分类型）只能以纯文本标签/Placeholder 展示，不得自造下拉列表或验证。

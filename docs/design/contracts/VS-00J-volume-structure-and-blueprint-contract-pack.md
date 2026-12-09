# VS-00J 卷结构与卷级蓝图 Contract Pack

> 状态：**Frozen（2026-10-22，作者"做 B11① 卷结构（大周期）"开工授权；§9 四项开放决策按建议默认拍板，可在对应 CP 内凭证据/作者裁决翻案）**；**CP0–CP5 已全部落地（2026-10-22），真实 Tauri au08 三轮扩展 PASS；长尾缺口见 ADR-0028 `## enforcement_gaps`**
>
> 授权来源：`docs/design/08-novel-element-model.md` §8 序位 6「卷级蓝图随『开新卷』创作动作提出时冻结」——作者 2026-10-22 拍板主线顺序 B13a → B11③ → B11①，B11① 即该创作动作的提出；`tasks/NEXT.md` B11 台账（volumes 表退化使用）；`tasks/slices/AU08-volume-structured-planning.md`（卷容器/逐章卷归属/目录分层已交付，本包只补卷级蓝图与动作，不重做）。
>
> 三条基准纪律适用：场景化验收红线（AGENTS.md）；contract pack 不授权代码实现，实现须经 slice（`tasks/slices/B11A-volume-blueprint.md`）与 ADR-0028；`novel_domain` 纯函数、`novel_persistence` Ecto、`novel_agent` 不得引用 domain/application 的 umbrella 边界不变。
>
> 关闭缺口：NEM-GAP-07（卷级蓝图无结构 + volumes 表退化）。**不关闭**：arc 对象化（NEM-GAP-02 余项）、五本账按卷聚合、`memory_items.volume_id` 接线。

---

## 现行卷章写入与纠错

2026-12-09 前向设计，作者已同意承接原有大纲领域定义，详细字段及实施待 [B93](../../../tasks/slices/B93-nonlinear-authoring-coordinate.md#大纲候选准入) CP0 核定。上游为 [08 §5.1.1](../08-novel-element-model.md#511-大纲作品结构与三态2026-12-09-作者同意承接原设计)、[21 §6](../domain/21-novel-object-model.md#6-主结构链) 与 [34 §4.3–4.5](../domain/34-novel-element-field-priority.md#43-main_outline)。卷仍为现役结构父级，arc 仍为原设计的卷内规划单位且未对象化，不改 ADR-0028。下文历史 Frozen/PASS 记录只证明当时实现；现 `propose_outline` 已非旧 `plot_outline`/ChapterPlanParser，当前 `volumes.blueprint`、`chapters.plan_direction` 只见 schema 承载而未核到完整现役生产/消费，不能据历史标记签收当前效果。

**规划采纳与结构写入分责。** 整书叙事方向、卷蓝图、已有章的章纲/细纲是设计态；明确规划并创建实际卷章是结构操作。纯规划候选可以没有章节数组；纯章结构操作则须明确、合法且完整地列出实际影响对象，不能把错误数组、空数组、任意文字、卷标题或未绑定的设计条目退化成单章。作者只确认大纲时不隐式创建卷章；对明确授权的组合目标，允许设计与实际结构同一候选/同一现采纳事务交付，不增加固定二次确认。不存在的未来卷/章的故事方向可先保留在适用的上层设计中，不虚构其实际身份；明确规划新卷章才形成新对象操作。章号是位置、chapter_id 是身份；对已有对象的规划修改必须绑定实际对象及基线，不按章号、同名标题或第一卷隐式 upsert。新建操作的最终章号、归属及默认结构（如明确需要第一卷）须在候选前核定并给作者可见预览；采纳时不得悄悄改变已预览对象。未涉及的正文、卷章和其他已确认设计不因采纳新规划而变更，原 §5 连续目录目标及稳定身份约束保持。

**现役最小实现方向（字段未冻结）。** 沿现 `propose_outline`/outline 候选及 `register_author_content` 合法登记入口明确表达规划作用域、实际操作与设计内容；保留同一个候选采纳系统。优先共用 `novel_domain` 的纯业务结构判定（先查重，不建通用验证框架），AgentTools 候选受理核结构和可解析目标，AdoptionRepository 在现 immediate 事务内以同一契约及当时真实身份、归属、基线和可用动作复核，并原子提交设计/结构效果及裁决。禁止继续 `[payload]` 兜底、静默类型转换、缺参猜章及新增平行写入路径。前端只展示实际候选的设计与结构影响，不自行补号或推断合法写入。已存在的历史待采纳候选无豁免：保留原文与身份，不自动换义；无从核实明确效果、目标和基线时不能执行，作者可舍弃或重新提出。合法的原文登记不绕过本契约，原文字节来源资格仍归 Q3C；既有裁决不倒写。合法结构变化通过现目录/档案/会话事实刷新及后继真实请求供给；设计态读取见 VS-00C §3.0.1.1。

作者已采纳的空章需要单独的、可理解的结构纠错动作，按实际稳定身份和关联内容确认及提交，保留历史回执；不以删除功能替代上述结构准入。非线性写作先核当前绑定位置、真实目录与正文覆盖、读资料位置和授权写入位置，沿 B93 原 CP0–CP4。首批只交付经确认的代表性设计与安全结构链，不重做全部创作能力、卷编辑器、arc 层或旧规划框架。

### 首批原生大纲交互契约（B93 CP0 详细评审候选）

2026-12-09 作者确认持久身份原则，承接 B25/B30、VS-00M R07/R08/B94、VS-00L/B91，不另建协议或运行实体。字段见 [34 §4.3](../domain/34-novel-element-field-priority.md#43-main_outline) 及本契约 §2.1；只保留一个现 `propose_outline` 和 `outline` 候选类型。以下是待实施核定的闭合 JSON 业务契约；普通 schema 描述结构，Domain 核跨字段及真实业务语义，不能依赖模型供应商校验。所有示例 ID/版本均为演示占位，非实际作品数据。

**持久身份与产生边界**

| 身份 | 真实 owner / 交互职责 |
|---|---|
| work / session / run / author input | 现实际作用域及 canonical 作者消息来源；工具不允许模型重填 scope |
| main_outline:<work_id> | 真实 Work 派生的唯一全书规划地址，未立纲也可定位真实缺席 |
| volume:<id> / chapter:<id> | 现稳定卷章主键；volume_blueprint:<id> 表示该卷设计材料，章设计与正文共享章身份但材料类型不同 |
| plot_point:<id> / revelation:<id> / scene_plan:<id> | 34 §4.3 的实际独立持久规划条目；作品及父容器不可混绑，不以标题/序位作为身份 |
| call_id / observation:<call_id> | 现实际原生交换身份及真实 observation；以 canonical 的 run_id/run_sequence、call_id 和实际 provider_call_ref 回查，不另建请求 ID；不能以猜中 ref 或相同文字代替实际读取 |
| artifact_id / source_tool_result_ref | 现候选唯一身份，真实闭合工具交换、来源 turn/session 与 Interaction 持久绑定；同候选目标的变化项按 (artifact_id,target_ref) 唯一定位，无独立裁决需求不再建 item 表或 ID |
| action_id / decision_ref | 现作者动作及已提交 Interaction 决议，不能由模型生成/自采纳；重传不重复写入，历史事实不自动成为当前设计 |
| 工具 schema_version / 候选 payload.schema_version | 真实采用的工具契约及持久候选解释形态，不等于材料版本；沿 RequestIR.tool_call_block 的现版本字段，拟 propose_outline/v2；已实施卷章档案读取 read_archive/v2，新增 outline/target_ref 时推进至 read_archive/v3；若原文登记入口改变同批明确其实际版本。由实际工具定义与实际发送请求派生，不由模型填、不使用默认 tools/v1 掩盖新语义。候选独立读取须带 app 生成的 outline-candidate/v2，旧记录保持原版本/未知，不补写历史 |

已有对象 ref 可以由模型从本次实际供应的材料选择，APP 分配所有新身份（主线规划单例除外，按真实 Work 派生）。候选的所有拟创建卷/章与规划条目 UUID 在闭合交换提交前产生，并在既有 artifact payload 原子持久保存；失败未提交不产生可回查候选。候选中的新 ref 只表示明确拟创建的对象，不授予正式设计/目录读取资格；作者采纳以同一 ID 实际物化，不再分配替代 ID。后续修改引用正式采纳的 ref；若候选尚未采纳或已舍弃，不能借其拟创建身份操作 canon。无必要新 ID 不造，实际身份来自现 owner。

**模型输入（同一有限业务结构）**

| 路径 | 形态与约束 |
|---|---|
| title | 可选非空候选标题，不是卷/章标题 |
| main_outline | 可选对象；target_ref 必须是当前真实 Work 的 main_outline:<work_id>（可由应用实际提供的 work_id 确定性派生，不要求先读未立纲）；其余仅 34 §4.3 五个设计键 |
| volumes | 可选非空数组，明确实际卷归属及申请操作 |
| volumes[].mode = bind | 必须有 target_ref=volume:<id>，当前作品真实卷；绑定本身不产生写入，至少有 blueprint/chapters 之一的实际操作；不带 seq/title 改名、移动 |
| volumes[].mode = create | 必须有正整数 seq、非空 title，不带 target_ref；可带 blueprint、chapters。明确开新卷时不强制预建章 |
| volumes[].blueprint | 可选，原 §2.1 十二个设计槽局部修改，不含 status/source_ref |
| volumes[].chapters | 可选非空数组，只含实际章操作，不是剧情节点列表 |
| chapters[].mode = create | 非空 title、明确 position（首个安全纵切仅支持 `{"kind":"last"}` 且只能在全书尾部追加）；不带 target_ref/seq；可带 summary、plan_direction。APP 分配拟建身份、派生最终 seq |
| chapters[].mode = update | target_ref=chapter:<id>，真实归属已绑定卷；至少有 summary/plan_direction 实际修改；不带 seq/title 等结构修改字段，不在新卷下绑定既有章 |
| plot_points / revelation_order / plan_direction.scene_plans | 可选非空操作数组，仅各自所属设计列表，不是正式卷章场操作 |

独立规划列表只允许三种具名操作：`create`（非空内容/scene 规划字段，不带 target_ref）、`update`（已有 target_ref，实际字段变化和/或位置变化）、`delete`（已有 target_ref，仅删除此规划条目，不删除正文或场）。create/update 可选 after_ref，指向同一已供应且保留的列表中的已有条目；null 表示移到首位，省略表示 create 尾部追加、update 保持原位置。按请求数组顺序得到实际最终序列；同一已存在目标在一次候选中至多操作一次，拒绝自指、跨容器、引用本批尚未持久的新 ID 或已删除锚点，明确预览最终顺序。修改文本不更换身份；同文不同身份可共存。删除列表中全部条目须明确各 ref，不能以空数组、null 或省略替代。标量缺失/清除/更新按 34 §4.3；不增加通用 patch DSL、隐式全量替换或自动依赖图。

顶层须有实际设计/结构效果。模型只能引用已有稳定身份，不分配新持久 ID、不填 app 的 basis/schema_version/source_ref/adoption_status/scope 等；错误类型、非法附带字段、重复身份/章号、空操作整项拒绝而不默默丢弃。对合法但无变化的请求明确反馈无候选。允许已有作者授权范围内组合设计与结构，同一次采纳；不能把纯整书设计或已明确禁止建章的目标解释为结构授权。新建实际卷/章限合法尾部追加，真实章号/归属在候选前确定，不根据当前第一卷、标题或缺号兜底；历史不连续不自动补造。插入、重排正式目录、移卷、改名及空章纠错仍属 CP1 后续确定性结构操作，规划节点的重排/删除不改变正式章节。

纯整书大纲（示例）：
```json
{
  "title": "全书主线",
  "main_outline": {
    "target_ref": "main_outline:WORK_ID",
    "synopsis": "沈砚从药材失踪案逐步查明账目背后的利益关系。",
    "plot_points": [
      {"mode":"create","content":"发现异常账册"},
      {"mode":"create","content":"调查证人"}
    ]
  }
}
```

已存在的剧情节点修改及移位（真实 ref 来自已供应设计）：
```json
{
  "main_outline": {
    "target_ref": "main_outline:WORK_ID",
    "plot_points": [
      {"mode":"update","target_ref":"plot_point:P2","content":"调查证人并发现其隐瞒线索","after_ref":null},
      {"mode":"delete","target_ref":"plot_point:P3"}
    ]
  }
}
```
未涉及 P1 不丢失、不换身份；此操作不创建、调整或删除章节。

明确组合开第一卷与第一章（空书；可同时有 main_outline）：
```json
{
  "volumes": [{
    "mode":"create","seq":1,"title":"第一卷",
    "blueprint":{"goal_conflict":"查明药材失踪经过"},
    "chapters":[{
      "mode":"create","position":{"kind":"last"},"title":"铜匣",
      "summary":"沈砚接受查账委托。",
      "plan_direction":{"plot_progress":"取得铜匣钥匙",
        "scene_plans":[{"mode":"create","title":"雨夜委托","goal":"确立调查目标"}]}
    }]
  }]
}
```

修改已有章设计（卷 bind 不等于卷被修改）：
```json
{
  "volumes":[{
    "mode":"bind","target_ref":"volume:V1",
    "chapters":[{
      "mode":"update","target_ref":"chapter:C1",
      "plan_direction":{"information_release":"只揭示记录矛盾，不揭露写账人。"}
    }]
  }]
}
```

### 候选的实际基线、作者裁决与事务（同一评审候选）

1. AgentTools 与现 Domain 纯业务判定先核形状及真实目标，再从当前作品读口取得必要同一快照。已有设计修改使用本次实际物理请求中合格的当前目标设计（含列表身份、需要的内容及顺序）；完整目标材料可沿同版本分页供给，不能用后台新读覆盖模型所见旧版。首次确无整书规划可由 APP 核真实缺席后提出，无额外固定判断轮。结构创建核实际目录与作者目标；身份与已读材料、当前授权是不同判据。
2. 持久候选复用原 envelope，payload 只存 app 归一后的操作、真实 target_ref（create 为已分配拟新 ID）、必要 basis 与实际变更预览。basis 记录本次实际依赖的 owner/结构材料版本、已供应 observation 身份及必要原值/位置，按当前 RequestIR/Observation 绑定；不是新的事实副本，未涉及字段不复制。设计写入基线以 [34 §4.3](../domain/34-novel-element-field-priority.md#43-main_outline) 的实际设计内容+最近成功采纳来源及身份为准，结构创建另核实际有序卷章身份、父级与占位。正文 base_hash 不能作为大纲版本；普通无关正文修改不取消设计资格。现 Work.revision 继续承担事务行更新，不把全部 Work 更新强制当大纲冲突。真实设计 A→B→A 保留不同采纳来源，旧候选不能仅靠内容 hash 相同通过。无持久来源的旧材料如实表示 unknown。禁止由模型构造 basis 或自行填新 ID。
3. 候选成功的现 Observation 回执使用 `content.status=tentative_created`；source_refs 只授予 artifact ref；proposed_effects 表示拟变更的实际目标/数量而非已写入事实，来自同一持久候选操作。应用在现 AuthoringSessionLog/Interaction 完整交换提交后才公布、供应或授予动作。候选无变化为 ok/no_change，无 artifact/动作；非法参数、过期材料等复用 unavailable/稳定 error_code/path/可修正 summary；错误形状同参不可重试，实际材料过期需重新读取，不把合法不同参数或新事实算成重复。由现 B91 反馈链处理，不新增次数上限。

候选持久化示例（现 envelope，以下为一个已知目标的修改；basis 与 before 仅示意实际材料，不是模型参数）：
```json
{
  "artifact_id":"art_1","artifact_type":"outline","title":"调整主线节点",
  "adoption_status":"TENTATIVE","requires_adoption":true,
  "source_turn_ref":"turn_1","source_tool_result_ref":"call_1",
  "payload":{
    "schema_version":"outline-candidate/v2",
    "basis":[{"target_ref":"main_outline:WORK_ID","source_version":"owner_v7","observation_refs":["observation:call_read_owner"]}],
    "main_outline":{"target_ref":"main_outline:WORK_ID","plot_points":[
      {"mode":"update","target_ref":"plot_point:P2","content":"调查证人并发现其隐瞒线索","after_ref":null,
       "before":{"content":"调查证人","after_ref":"plot_point:P1"}}
    ]}
  }
}
```
source_interaction_id/source_session_id 由现存实际行派生，不重复生成。 例中 call_read_owner 是实际完整供应整书规划的观察，不是 VS-00C 定点读取 P1 的 call_read；两种 selector 的读取版本不能互借。新建操作在归一候选内的 target_ref 由 app 分配；before 只含展示/解释实际变化所需的原字段/位置。候选项引用使用 (artifact_id,target_ref)，整个候选一次裁决，不暗示单项采纳能力。

模型回执示例（Observation 现信封，其余公共字段按现 block 构造）：
```json
{"type":"observation","call_id":"call_1","status":"ok","source_refs":[{"ref":"artifact:art_1","label":"调整主线节点"}],"content":{"material_kind":"proposal_receipt","artifact_type":"outline","artifact_id":"art_1","status":"tentative_created","proposed_effects":[{"target_ref":"plot_point:P2","mode":"update"}],"summary":"待采纳：调整一个剧情节点，不创建章节。"}}
```
```json
{"type":"observation","call_id":"call_2","status":"ok","source_refs":[],"content":{"material_kind":"proposal_receipt","status":"no_change","summary":"当前设计已包含该内容，本次没有产生候选。"}}
```
```json
{"type":"observation","call_id":"call_3","status":"unavailable","retryable":false,"source_refs":[],"content":{"error_code":"invalid_outline_structure","path":"volumes[0].chapters","summary":"章节操作必须为非空数组，请修正。"}}
```
材料过期用 outline_basis_stale 等稳定业务错误表达需重读，不能把新观察当旧观察；实际目标不存在/跨作品/非法引用按真实身份错误反馈。工具 schema_version 从真实请求采用的 definition 绑定至 canonical call block，回执沿同一 call_id；provider 原始传输身份保留，不能虚构回执来源。

4. 作者端复用现可用 accept/discard；前端展示同一持久候选的实际目标名、前后字段/顺序、拟创建/删除的规划条目与实际卷章效果，内部 ref 不夹在作者叙事中。作者动作仍为 `author_action`，只回传真实 action_id/action_type/source_turn_ref/target_ref/idempotency_key，不重新提交设计 JSON、章号或版本。结构化候选不通过通用 edited_content 修改，正常对话重新提出候选；旧候选若被明确放弃走现 discard，不自动替作者裁决。
```json
{"action":{"action_id":"accept:art_1","action_type":"accept","source_turn_ref":"turn_1","target_ref":"art_1","idempotency_key":"accept:turn_1:art_1"}}
```
舍弃使用现 discard action，保留真实来源及舍弃决议，不写正式设计，不物化拟创建 ref。已存旧候选原件可回查/舍弃；缺明确操作、身份、实际基线或旧形状非法不能写作品，不按当前目录重解释；通过对话重新提出合法候选。旧 chapter_plan 写入分支如无现役独立消费者则退役，历史标签仅保留必要解释。

5. 采纳沿 AdoptionRepository.decide 的现 immediate 事务，在实际候选、作品、作者动作与 basis 下确定性核当前目标、身份/位置/版本、范围及最终效果，使用明确 insert/update/delete（delete 仅规划条目），原子提交设计/结构效果及真实裁决；任何一项失败全部回滚、候选未解决、无成功回执。新 ID 采用候选保存值；其他字段、已存在身份、正文、使命不变。禁止旧 [payload] 兜底/seq upsert/重复正文写入入口。响应沿现 action_status/effect/decision_ref；`adopted_effect` 的实际 changes 是同一已提交效果，不把拟创建对象或未修改值冒充已提交事实。B46 原重传/冲突义务保持，不由本次设计代签。
```json
{"action_status":"adopted","source_turn_ref":"turn_1","target_artifact_ref":"art_1","duplicate":false,"decision_ref":"interaction:DECISION_ID","effect":{"kind":"outline","changes":[{"target_ref":"plot_point:P2","mode":"update","owner_ref":"main_outline:WORK_ID"}],"material_versions":[{"target_ref":"main_outline:WORK_ID","before_version":"owner_v7","after_version":"owner_v8"}]}}
```
实际提交前后的设计 owner 版本及受影响的结构版本作为同一 adopted_effect.material_versions 的历史事实保存，一 owner 一项；新结构对象的 before_version=null 只表示事务核定该对象原先不存在，不能把未知版本写成 null。实际来源沿已提交 candidate/decision/设计 owner 的 source_ref 回查，不根据之后的当前值推断旧 after_version，不保存第二份全文。拒绝采纳返回现错误回执、无 effect/decision_ref 成功值；舍弃返回实际 discarded 决议、无 canon effect。后继实际请求沿 SessionHistory.supply_decisions 真实 scope_update.author_decisions 供应已提交事实；该事实只证明当时作者裁决和已提交效果，不把旧设计全文升为当前材料。当前设计从 VS-00C 同源读取及资格机制获得；未采纳的拟新 ID 不进入正式目录/正文探索。

6. 原文登记与协议：`register_author_content` 的 outline 入口必须与上述候选语义共用，不能借通用 payload 或 app origin 元数据绕过。结构提炼不是逐字原文，原文身份/实际完整字节证明仍沿 Q3C/B87/B94；只有真实资格成立才标 author_verbatim，否则保留原话并明确使用模型结构化设计提案，无法证明的原文登记不报成功。是否需要调整既有工具版本由实际入口的契约变化确定。三种 provider wire 消费同一实际工具 definition，不增加动态 ref enum 或另造 JSON 请求协议；历史 canonical 及物理请求原件不重写。 现实际工具规格规范化视图若省略 schema_version，须保证内部 actual_request.tools 的定义与 canonical call block 所记录版本同源；版本只服务真实契约解释，不在各 wire 再拼接一份 schema。

**承接原引用语义**：§2.1 历史蓝图 climaxes/buffers 的章标题文本只作作者可读描述，不是机器定位、执行授权或稳定关系；若实际操作绑定已存在章，使用真实 chapter ref，不能按标题猜。未物化未来章仍可作规划描述，不伪造正式 ID。已供应材料、模型声明使用的依据与候选执行基线分别保留，不能从实际供应推定模型使用全部材料；沿 VS-00M 既有来源证据纪律。首批不因可能的节点与章节关联需求新建剧情关系图。

**首批实现前核定（2026-12-09，当前 dev 快照与现役消费者）**：承接 34 §4.3 存量核定，原 map 内没有需批量赋址的旧规划列表。实际 AdoptionRepository.adoption_records/available_actions 是 inbox 与事务共用的动作投影。只读核到 14 份 outline（11 ACCEPTED、2 TENTATIVE、1 DISCARDED），没有 chapter_plan；两份旧待采纳的 chapters 是非空旧数组，但无明确操作、稳定身份基线和 schema_version，不以合法旧形状冒充可执行新候选。保留原件与 discard，同一现资格投影不再提供无依据的 accept；事务同样消费，不自动迁移、采纳或舍弃，不重放已提交历史效果。chapter_plan 无现役生成及独立写入责任，首批退役其写入分支；历史说明仅在真实消费者需要时保留，不增加兼容路径。原标量章设计和章摘要继续可读/可改。

**工具版本与实际入口**：2026-12-09 读取前置检查点已修改现 RequestIR.Tools.schema_version、AuthoringAgent 的实际 call block 构造及 RequestIR.append_assistant_result，由 actual_request.tools 中真实定义读取契约版本。read_archive/v2 当前仅标识已实现的卷章目录/归属读口（旧工具入参保持不变）；下一纵切实际开放 outline/target_ref 时改为 read_archive/v3；propose_outline/v2、outline-candidate/v2、原文登记入口变更的版本仍按本节候选实施，不能把未开放能力标成已实现版本。实际定义存在但原未声明版本的现工具沿 tools/v1，未找到实际定义返回未知，不造版本 registry，不改 provider 原有 schema 传输。严格编译及不启库的 RequestIR 直接测试通过；原生真实请求和历史持久回查仍待纵切验收。若后续插入/移动实际公开扩展 schema，在同一工具定义及 call block 上推进版本，不平行保留旧写入口。

当前 register_author_content 的 outline 入口共享 exec_propose、直接标 author_verbatim，不能证明真实原文来源。结构化提炼通过 propose_outline 正常提案；尚无合法原文来源绑定时，对该 outline 原样登记明确返回可纠正说明，保留作者原文，不暗中改写、转提案或报成功，Q3C 独立原文义务不被代签。APP 不以词表/额外模型轮猜普通自然语言授权；有明确结构化作用域时沿真实 owner 核定。模型是否正确选择纯规划或明确结构操作由真实语义验收，APP 确定性保证纯设计无结构副作用、结构写入仅发生于作者实际采纳明确预览的合法操作。

**作者预览**：现 AdoptionCards.candidateBody 仍按旧章节数组自行补号；新 outline-candidate/v2 必须使用已持久候选的实际设计/结构变化、身份、前后位置及作者可理解的名称；纯规划不建章，旧候选历史可读但不暴露无资格采纳动作。继承最新 [UI41 阅读位置归作者](../ui/41-workbench-layout.md)：持续交付、采纳及事实刷新不抢占作者历史阅读位置，复用现 B91 时间线局部滚动职责，不增加服务端位置状态。after_ref 的列表操作按输入顺序逐项求最终序列，每一步是立即放到该锚点之后，完整实际顺序由 APP 在候选前确定并展示。

本节为 CP0 首批实施评审基线：当前 dev 存量及现役边界已核，具体字段及最新工作树仍需实施前对账；不声明产品已实现、不授权真实作品迁移或删除。B91 仍是当前主线；安全大纲纵切后紧接下节新增章间插入、移动、改名及正式空章纠错，再闭合原非线性位置义务。

### 章间插入与叙事顺序调整（B93 CP1 必要产品能力，2026-12-09）

**真实需求与目标。** 作者通过自然语言提出在既有章节之间插入群像章、调整章节叙述顺序等创作目标，应能在现对话工作台收到真实可执行的结构候选，审阅并采纳后由应用完成实际结构调整。不得把目标降格为末尾建章、手工调序或让模型逐章改号；也不要求作者必须使用拖拽编辑器。只讨论方案时不写正式结构。规划设计、实际结构和正文实现仍分责；用户明确授权组合目标时沿现候选采纳机制协调交付，不凭讨论文本自动写入。本节明确产品效果与不变量，不提前冻结具体工具字段或新增工具数量。

| 必要能力 | 真实语义与边界 |
|---|---|
| 创建与插入 | 明确目标卷及相对于真实章身份的插入位置（首位、尾部、某章之前/之后），应用分配新章稳定身份并派生最终连续章号；非空正文须走真实正文候选语义，结构候选不假称正文已写。 |
| 移动与批量重排 | 移动一章或按明确方案调整一组已有章及新章的最终叙事顺序；已有章身份保持，未涉及章保持相对顺序，不让模型承担全量重编号。 |
| 改名与正式空章纠错 | 改名仅改变目标标题；空章退出目录按既有正式资产纠错边界执行。非空章删除不由本节授权。 |
| 后续边界 | 跨卷移动须核父级归属与全书顺序的共同语义；拆章、合章改变正文及来源关系，不等同目录重排，待真实场景与既有契约核定后实施，不为此延迟本批插入/移动。 |

**身份、候选及事务。** 复用 B25/B30 原稳定章身份与本契约 §5 连续目录目标，章号是当前位置而非身份。候选前读取真实目录与必要基线，明确已有对象身份、拟建对象、卷归属、位置锚点和调整后的实际章序，向作者展示变更前后顺序及受影响范围。APP 分配拟新身份，沿现 `outline` 候选及 author_action 采纳边界优先复用 `propose_outline`；具体业务形状 CP0 查重核定，不新建通用操作 DSL、独立裁决账或平行写入接口。采纳时由应用基于现权威目录和版本在同一事务内确定最终合法顺序、维护唯一约束与连续编号、提交结构变更和实际裁决；错作/错卷、缺失或已变更锚点、基线冲突、重复身份或部分失败不得造成误覆盖、部分成功或旧候选按新章号重绑。重传沿 B46 既有语义；舍弃不改变结构。已有正文/场/版本/历史来源和未涉及设计不随章序改写，不为重排复制或重新创建已有章节。

**后继消费。** 同一已提交结构变化使现目录、阅读、导出、档案、作者目标坐标和模型实际材料读取采用当前顺序；依赖位置的记忆、伏笔、前后文约束及账面判断按 B64/B67 既有资格规则重新判定，不把旧序位继续当当前事实，也不无条件撤销仍有效的独立依据。历史回执保留当时对象身份和实际变化，当前显示派生现章号；旧正文候选按稳定身份及真实依赖基线判定是否仍可采纳，不仅因号码变化就误绑或全部废弃。不得仅改 UI 目录、仅补 prompt、仅交付工具调用或靠模型自报完成代签上述结果。

**CP0 建议统一位置契约（待实施核定，不新建工具）**：首个安全大纲纵切即用 `chapters[].position` 替代模型输入新章 seq；模型表达业务位置，APP 计算最终章号并保存实际预览。首个纵切只开放 create + position.kind=last（目标必须是全书尾部的合法卷）与已有章设计 update；紧接本节扩大同一 propose_outline 的 position.kind 为 first/last/before/after，其中 before/after 必带同作品、同目标卷的已有 `anchor_ref=chapter:<id>`，first/last 不带锚点。已有章移动及改名沿已有 mode=update、真实 target_ref 分别增加显式 position/title 字段，summary/plan_direction 仍只修改设计；缺席字段保持，不能提供 seq 或借题名定位。以同一结构候选组合多章创建/移动/改名；原完整可用目录及稳定身份是依赖，未采纳的拟新 ID 不作为其他候选正式锚点。现范围只做同卷移动和全书连续章号派生，跨卷已有章移动、拆合章及非空章删除保持原独立边界。未开放的能力不出现在实际工具 schema/回执中，不因目标契约文档存在而宣称可用。

插入群像章的建议模型入参（示意 ref，非真实数据）：
```json
{"volumes":[{"mode":"bind","target_ref":"volume:V1","chapters":[{"mode":"create","position":{"kind":"after","anchor_ref":"chapter:B"},"title":"众人夜议","summary":"由群像视角呈现各方抉择。"}]}]}
```
移动及改名（仅实际结构操作，不改正文或设计）：
```json
{"volumes":[{"mode":"bind","target_ref":"volume:V1","chapters":[{"mode":"update","target_ref":"chapter:H","position":{"kind":"before","anchor_ref":"chapter:E"},"title":"夜议之后"}]}]}
```
按请求列出的章操作顺序在当前有序身份列表逐步求合法最终结构，每步 before/after 为当时直接相邻的位置；同一已有目标在本候选中至多操作一次，不允许自锚、错卷或不存在锚点。同一间隙批量插入且要求保持输入顺序时使用右侧已有章的 before（尾部使用 last）；不要求模型传全部章序或逐章重编号。APP 为 create 分配拟新 UUID，按卷归属与全书顺序派生 seq，保存原候选 basis 和所有实际受影响章的 before/after 映射（含被动重编号的章，不复制未涉及正文/设计）；预览与已提交 adopted_effect.structure_changes 使用同一身份、归属及真实序号，历史 before/after 不用后来目录推断。读取资格与写入基线分责：候选来自真实完整有序目录；结构基线由实际有序卷/章身份、父级、位置及影响预览的标题等结构字段派生，不含正文 hash/章纲全文；普通 archive 页若包含正文状态等变化，按现观察资格重核，不能把整页的无关内容变化当已持久结构候选冲突。

当前 ReadingProjectionRepo.toc 按卷序后章序，chapter_directory 按全书 seq；CP1 核合法顺序一致及现唯一约束 chapters(work_id,seq)，已有真实不一致明确说明、不无授权修复。沿 B30 Q04 已有事务不变量，在现 AdoptionRepository.decide immediate 事务中复核真实结构 basis、确定当前合法最终映射；需要交换/后移时先将实际变动行暂置于未占用正整数保留区间，再落最终连续 seq 并插入拟新对象（事务内，不对外暴露临时位置），任一失败整笔回滚。不恢复退役 renumber capability 或另建 writer。正文 create 目前仍经 resolve_prose_chapter/ensure_default_volume/upsert_chapter 独立创建，实际可绕开目录不变量；CP1 结构纵切必须核定该现役消费者并使合法新增章复用同一确定性结构写入边界，已有 planned 章按稳定身份写正文，不为写第 N 章擅自补齐缺失章或按已占 seq 改章。未采纳的多份正文候选仍可独立存在，正式结构写入条件另核，不把 B91 持续候选交付退化成只能按顺序生成。旧正文候选按其真实依赖基线与原目标身份判定资格；仅章号变化不等同正文变更，B64/B67 位置依赖由真实消费者复核。空章纠错仍按原任务的关联影响及作者确认独立核定，不隐式删除正文。

**实施边界。** 前述首批大纲契约（尾部追加、纯规划与实际结构准入）继续独立成立；在安全大纲纵切后紧接 CP1 交付上述当前必要结构编辑，不能无限推迟到全部非线性坐标实现后。执行顺序、独立反例及桌面证据见 [B93 章间插入与叙事顺序调整](../../../tasks/slices/B93-nonlinear-authoring-coordinate.md#章间插入与叙事顺序调整)。本次为作者反馈后的设计登记，不声明已实现、不授权改动真实作品。

## 1. 范围与真实作者问句

| 对象 | 真实作者问句（答不出即砍） |
|---|---|
| 卷级蓝图（E14-E17） | 我写到第二卷时，AI 知不知道这一卷要解决什么冲突、哪些支线该启动/收束、哪里该放高潮和缓冲、什么时候引入新地图/新人物？ |
| 卷结构写入 | 分卷规划被采纳后，卷行除了标题还留下什么？作者能不能看到并核对？ |
| 开新卷动作 | 作者说"开第二卷 / 该换地图了"，系统能不能先给方向候选、再让作者定卷纲，而不是凭空开一个空卷？ |
| 卷级收束 | 每卷可以有本卷小收束；这个"小收束"和全书"禁终局"守则谁优先？ |
| 计划卷数与事实卷数 | 作者立项说 2 卷、实际写到第 3 卷时，系统以哪个为准、是否会被静默改写？ |

非目标（本包明确不做）：

- arc 对象/表（`volume -> arc -> chapter` 的 arc 层仍无对象，NEM-GAP-02 余项）；
- 五本账按卷聚合与 `memory_items.volume_id` 召回接线；
- 卷内章号局部序列（AU08 已裁决 `chapter.seq` 为 work 级全局，本包不推翻）；
- 卷改名/重排 UI、卷蓝图作者手编 UI（CP4 只做只读展示）；
- E14-E17 背后的完整枚举与字段全集（本包只冻结最小结构化槽，见 §2）。

---

## 2. 卷级蓝图对象（E14-E17 最小结构化槽）

### 2.1 存储位（第四纪律阶梯：既有 map 列承载）

`volumes` 表**新增单列 `blueprint`（`:map`，nullable，默认 nil）**，不加 E14-E17 多列。理由与 `chapters.plan_direction`（NEM04/VS-00C）同款：卷级蓝图是**设计态 map**，键集合会随创作动作演化，map 列避免每加一个要素就 migration；物化/读取仍由 domain 纯函数白名单归一，不做自由 map 透传。

```text
volumes
  id / work_id / title / seq / status / timestamps      # 既有
  blueprint :map | nil                                   # 新增（本包）
```

`blueprint` 键集合（string keys；空值丢弃；**键不存在 = 未立蓝图**）：

| 键 | 要素 | 类型 | 语义 |
|---|---|---|---|
| `status` | — | enum | `TENTATIVE` / `CONFIRMED` / `AUTHOR_EDITED`（与 `chapter_mission_status` 同款三态；作废=删键） |
| `source_ref` | — | string | 来源引用，`artifact:<artifact_id>`（与 `design_ref` 同风格） |
| `goal_conflict` | E14 | string | 本卷要解决的核心冲突/任务 |
| `arc_stage` | E14 | string | 本卷人物走到弧光哪一步 |
| `map_boundary` | E14 | string | 本卷地图/副本/舞台边界 |
| `subplots_start` | E15 | string | 本卷启动的支线 |
| `subplots_advance` | E15 | string | 本卷推进的支线 |
| `subplots_close` | E15 | string | 本卷收束的支线 |
| `climaxes` | E16 | string | 小高潮/爽点位置（**用章标题引用**，见 §2.2） |
| `payoff_density` | E16 | string | 爽点密度/节奏说明 |
| `buffers` | E16 | string | 缓冲章/过渡位置（章标题引用） |
| `new_characters` | E17 | string | 本卷引入的新人物 |
| `new_settings` | E17 | string | 本卷引入的新设定 |
| `new_maps` | E17 | string | 本卷引入的新地图/副本 |

**引用口径（冻结）**：蓝图里提到具体章时**只能写章标题文本**，不写数字章号。理由：章号是 work 级全局派生值（AU08 CP1），卷内"第 3 章"与全局 seq 不一致时必然误读；章标题是作者可核对、可从 `chapters.title` 反查的稳定文本。

### 2.2 卷身份（稳定键）与改名语义

- **卷身份 = `(work_id, seq)`**；`title` 只是属性。
- 卷蓝图块若携带卷序号（`序号：N`）：物化按 `(work_id, seq)` 解析；同序号卷已存在时，**只在标题不同时更新 title**（采纳新大纲即作者授权改名），不得新建重复卷。
- 旧格式（只有逐章 `所属卷：卷标题`、无卷蓝图块）保持 `(work_id, title)` 幂等与既有行为**逐字节一致**（AU08 兼容口径）。
- 卷序 append-only（`max(seq)+1`）；本包不提供卷重排/删除。

### 2.3 卷行状态修复

`insert_volume` 目前恒写 `status=COMPLETED`（B11 侦察实锤），使卷状态机建立在假值上。本包冻结：

- **规划物化**（章计划/卷蓝图采纳）建出的卷 → `status=PLANNED`；
- **正文采纳**在无卷信息时自动建的规范单卷 → 保持 `COMPLETED`（存量/单卷逐字节等价，不推翻既有数据语义）；
- 卷状态推进（PLANNED→DRAFTING→COMPLETED）本包不新增自动推进，留给后续真实动作拉动。

---

## 3. 产出路径

### 3.1 路径 A（CP2，本周期）：plot_outline 批量产卷蓝图块

`plot_outline` 是既有唯一规划产出动作（capability 目录已宣称"规划卷纲"，`volume_plan` write scope 早已留位但无消费者）。本包把留位兑现：

- 仅当作品 `planned_volumes > 1` 或作者本轮显式要求分卷规划时，prompt 在既有章块格式之外增加**卷蓝图行**（每卷一行，`｜` 分隔子槽，与场次行同款解析纪律）：

```text
卷蓝图：第一卷｜序号：1｜目标冲突：…｜弧光阶段：…｜地图边界：…
｜支线启动：…｜支线推进：…｜支线收束：…｜高潮章：章标题A、章标题B｜爽点密度：…｜缓冲章：…｜新人物：…｜新设定：…｜新地图：…
```

- `ChapterPlanParser` 先抽取卷蓝图行（**抽离后再参与章块解析**，防 `第二卷：裂变` 被当章起始行劈出假章），产出 `volume_blueprints: [%{seq, title, blueprint}]`；无卷蓝图行时键不存在、一切现状不变。
- 物化：采纳该 `outline_draft` 后逐卷 `upsert_volume_blueprint(work_id, seq, title, blueprint)`（§2.2 解析顺序）；同时既有逐章 `所属卷` 继续决定章归属（两条口径不冲突：蓝图定"卷是什么"，章标注定"章挂哪卷"）。
- 卷蓝图是**采纳产物的一部分**：未采纳的候选不写 `volumes`（ADR-0019 INV-1）；采纳即作者对卷纲的定稿授权（32 §6.4 卷纲定稿语义，不新增确认门）。

### 3.2 路径 B（CP3，后续 checkpoint）：开新卷动作

**默认形态 A（§9 决策①）**。作者准备并发送下一卷目标，主 Agent 的原生 `plot_outline` 沿用现有大纲候选类型，消费应用绑定的卷范围。

显式下一卷目标的 `volume_scope` 是该次作者提交的应用范围事实。复用作者接收记录与初始 AgentRun `authority_scope` 持久化，同一消息身份不能替换或省略范围。运行准备与接收候选时按当前作品目录复核范围；恢复使用原运行事实，不能重新推导并扩张原授权。作者调整目标或回答形成新目标版本后解除旧范围。范围不等于采纳许可，不落作品事实，不由模型计划授予；旧强制规划标记已退役。

- 作者从档案准备下一卷目标，`get_toc.next_volume_scope` 提供机械目录范围，经普通 `user_message.volume_scope` 与实际编辑原话明确提交；自然语言规划仍由主 Agent 判断，普通未绑定输入不凭词面自动获得该动作范围。
- 主 Agent 的下一卷范围内只产**下一卷**的卷蓝图 + 该卷前若干章计划（候选仍是 `outline_draft`，走既有候选卡/采纳管道）。
- 采纳后按 §2.2 建/更新卷行 + 蓝图，章计划照旧落章。
- 明确不做：新 artifact_type、新卡型、独立"卷管理"页面；如后续真实作者反馈需要独立入口，再按 ADR 修订。

### 3.3 不产出蓝图的合法情形

- 单卷书（`planned_volumes <= 1`）：不发卷蓝图指令，行为与今天一致；
- 作者不要求分卷、计划无卷蓝图行：不伪造蓝图（键不存在）；
- 蓝图缺子槽：允许部分填写，缺省键不存在（诚实缺席，不写 `N/A`）。

---

## 4. 消费面（每个都必须有真实消费者，否则砍）

| # | 消费面 | 投影 | CP |
|---|---|---|---|
| 1 | 档案「大纲与结构」 | 卷头下只读显示蓝图要点（目标冲突/支线/高潮/新要素），无蓝图不渲染 | CP4 |
| 2 | 规划上下文 | planner 注入「当前卷蓝图 + 本卷进度」（章数/已写章标题），WritingCoordinate 带 `volume_ref` | CP4 |
| 3 | 写作/章使命上下文 | `chapter_mission_inputs` 取当前卷目标冲突/弧光阶段作为设计态输入（缺省不注入） | CP4 |
| 4 | 探索面 | `chapter_read`/profile 探索面同批可读当前卷蓝图与卷分布（08 §8 探索面同步律） | CP4 |
| 5 | 卷级收束 | `WorkSkeleton` 卷内守则（本卷可小收束；全书禁终局优先） | CP5 |
| 6 | 三态对账 design_ref | 卷蓝图 ref 形状冻结为 `volume_blueprint:<volume_id>`，供后续 R2/承诺账引用（本包只定形状，不接线） | CP4 |

---

## 5. 不变量（冻结）

1. **I-VOL-1 章归属唯一**：每章恰属 1 卷（既有 `chapter.volume_id` non-null），卷蓝图不改变章归属判定。
2. **I-VOL-2 章号全局**：`chapter.seq` 在 work 内全局唯一单调（AU08 CP1 裁决不变）；卷内局部序号只能是派生值，不得落列/写入。
3. **I-VOL-3 卷身份稳定**：`(work_id, seq)` 是卷身份；标题可变；采纳新大纲不得因改名新建重复卷。
4. **I-VOL-4 退化等价**：无卷蓝图（`blueprint` nil）时 TOC、探索面、prompt、面板输出与今天逐字节一致。
5. **I-VOL-5 采纳边界**：卷蓝图只经 `outline_draft` 采纳进入权威层；未采纳候选不改 `volumes`；作者裁决只经既有 author_action（不新增静默写路径）。
6. **I-VOL-6 意图/事实分离**：`works.planned_volumes`（意图）与 `volumes` 行（事实）不一致时不得静默改写任一方；由 CP5 设计负债规则提示，不阻断写作。
7. **I-VOL-7 收束优先级**：全书收束守则（距目标体量尚远禁终局/完结）优先于卷级收束；卷级只允许"本卷收束/转入下一卷"措辞。
8. **I-VOL-8 设计态边界**：`blueprint` 是设计态，不写作品事实/记忆/账本；brief/上下文可读，采纳链仍只写 `volumes` 行。

**I-VOL-2 后续目标裁决（2026-11-30，作者同意；[B93](../../../tasks/slices/B93-nonlinear-authoring-coordinate.md) 待实施）**：正式作品章节目录以实际存在的章对象按全书叙述顺序连续编号 1..N；`chapter_ref` 是稳定身份，`seq` 继续承担全书排序与作者可见章号，不另设卷内或创作顺序持久编号。新建、插入、删除、重排的权威结构变更经既有作者裁决与 B30 原子结构维护边界，不能把编号变化当作正文变化或默默改换对象身份。非线性创作由现写作坐标及实际实现状态表达，详见 [VS-00C §3.0.1.1](VS-00C-creative-context-assembly-contract-pack.md#3011-非线性创作与共同位置感知2026-11-30-作者确认目标b93-待实施)。当前生产仍允许跳号；CP0 先核跨卷排序、重编号依赖、实际作者数据处置及回滚，明确一次性迁移或作者结构裁决方案再实施。不得把历史缺号当成真实未写章并自动补造，也不得在未核作者数据及引用影响前静默改号；不改历史夹具/证据给新规则代签。不在 B87 中提前启用新约束。

**2026-12-08 作者确认：正式作品资产须能纠错，章节缺口归 B93。** 已采纳的异常空章表明采纳不是不可逆终点；作者必须能按稳定对象身份纠正正式结构。沿现役 Work/Volume/Chapter 与真实作者动作、事务及事实投影落实；章节退出正式目录后，目录、阅读、统计、写作位置及模型当前材料须一致，原始创作历史、采纳事实和历史身份不篡改，旧 ref 不重绑。具体持久处置（归档/移除）、非空正文及关联资产、连续编号及版本边界由 CP0 核定；真实作者数据处置另获授权。不恢复 B30 退役实现或搭建通用 CRUD/撤销框架。

---

## 6. CP 路线（与 slice 档一致）

| CP | 内容 | 独立交付 | 依赖 |
|---|---|---|---|
| CP0 | 本 pack Frozen + ADR-0028 + slice 七问 + 相关设计文档留位修订 + NEXT 拆分 | ✓（纯文档） | — |
| CP1 | `volumes.blueprint` 迁移 + Volume schema/domain `VolumeBlueprint`（归一/渲染/三态）+ 卷状态修复 + 采纳 upsert + 读投影暴露 | ✗ 必须与 CP2 同批 | CP0 |
| CP2 | prompt 卷蓝图块 + parser 卷块抽取 + 物化 + 候选卡展示 | ✗ 与 CP1 同批 | CP0 |
| CP3 | 开新卷动作（作用域 A）+ 判断/规划链 + 候选→采纳 | ✓ | CP1/CP2 |
| CP4 | 卷蓝图消费面（档案/规划/章使命/探索/坐标/design_ref 形状） | ✓ | CP1 |
| CP5 | 卷级收束 + 计划卷数/事实卷数负债规则 + 真实页面验收 | ✗ 与 CP4 同批验收 | CP2/CP3/CP4 |

CP1+CP2 不单独算 done（"只建字段/只加解析"是 AGENTS.md 禁止的任务形态）；CP4+CP5 必须由外部自动化驱动真实页面（扩 `au08-volume-structured-planning`，优先扩既有场景而非新建）。

---

## 7. 与 B11③（场级 craft）的协同

两者都改 `plot_outline` prompt 与 `ChapterPlanParser`：B11C 先落（场次行 E25-E30 扩展），B11A CP2 复用同一"行块抽取先于章块解析"纪律；卷蓝图行与场次行共用 `split_label`/`label_line?` 防护，**不得**让卷块标题劈出假章（`第二卷：裂变` 是已知雷）。两批 parser 改动若同时在场，按"卷蓝图行 → 场次行 → 章块"顺序单趟抽取。

---

## 8. Proof

- CP0：本文 + ADR-0028 落档；`mix run scripts/adr_trace.exs` 保持绿（ADR-0028 Proposed 不参与门禁）；`node scripts/next_task_check.mjs` 绿。
- CP1/CP2：domain 归一/渲染/三态单测；parser 卷块单测（含假章负例、无卷块字节等价）；物化单测（幂等/改名不建重复卷/单卷退化）；`reading_projection` 无蓝图字节等价；全量后端回归。
- CP4/CP5：扩 `au08-volume-structured-planning` 真实 Tauri：作者规划多卷 → 采纳 → 档案可见卷蓝图 → 写作/规划上下文带当前卷目标 → 卷级收束措辞不越全书终局门禁；I1/I2/I3 绿。

---

## 9. 四项开放决策（作者开工授权按建议默认，可翻案）

| # | 决策 | 默认（已按此冻结） | 翻案条件 |
|---|---|---|---|
| ① | 开新卷入口形态 | **A：复用 plot_outline + `volume_scope` 作用域**，不新增 capability/artifact 类型/卡型 | 真实作者反馈需要独立卷管理入口时按 ADR 修订 |
| ② | 卷级收束语义 | 允许"本卷小收束/卷终局"，**全书禁终局守则优先**；任何"全书完结/大结局"仍由全书进度门禁裁决 | 长篇狗粮证明需要更强的卷级门禁时另行冻结 |
| ③ | 卷蓝图是否必须采纳才生效 / 定稿后才允许批量写该卷 | **采纳才生效**；**不新增**"定稿后才允许批量写该卷"的 gate（32 §6.4 只作策略默认，不升级为阻断） | 真实误写事故拉动时再冻结 |
| ④ | `planned_volumes` 与事实卷数不一致 | **事实优先**，不静默改写任一方；CP5 设计负债规则提示，不阻断写作 | 作者明确要求以意图为准时按 ADR 修订 |

---

## 10. 变更记录

- 2026-10-23 — **R10/R11 finding 真实触发验收补齐**：扩既有 tauri 审读场景 `au13-review-adjudication-roundtrip`——seed `planned_volumes=4`、事实 3 卷（第 1 卷有蓝图、第 2/3 卷缺蓝图）、计划第 3/4 章分到第 2/3 卷 → 真实页面「发起全书审读」产出 8 处偏离（4 `arc_stalled` + 1 `premature_finale` + 1 `volume_plan_mismatch` + 2 `volume_blueprint_missing`）；断言 R10 文案「立项计划 4 卷，实际已建 3 卷」+ `work:planned_volumes=4`/`volumes:actual=3` source_refs + 不阻断写作，R11 逐卷卷名 + `volume:<title>` refs，并从真实 `get_review_report` 数据断言三条卷债 `proposed_disposition=revise_design`；三条卷债各走真实「修订设定」correction intent 回对话流，全部处置后报告清空、rail 计数归零；`au14-finding-inventory-arc-loop` 回归 PASS。产品代码零改动（规则实现已存在），slice 见 `tasks/slices/R10R11-VOLUME-DEBT-SCENARIO.md`。
- 2026-10-22 — **CP3 开新卷动作落地（形态 A）**：`plan_next_volume` Channel（服务端机械读 TOC → `VolumeScope`，不靠模型/前端猜 scope）+ scope 透传进 planner prompt（「本轮规划范围（机械给定，不得改）」段、scope 版分卷指令、carry `planning_scope`）+ 档案「规划下一卷」入口；真实 Tauri au08 第三阶段 PASS（scoped 候选只产第三卷蓝图+3 章→采纳→三卷 TOC 5/7/3、第三卷 CONFIRMED/source_ref 绑定、章 seq 1..15、前两卷不变、planner prompt 机械范围 5/5 片段且旧全书卷数指令 0 次）。**CP0–CP5 至此全落。**
- 2026-10-22 — **CP5 卷级收束与负债规则落地**：`WorkSkeleton.volume_closure_directive/3`（全书收束优先；本卷写完/接近收束（卷级阈值 0.8）/一般卷三档）在 CP4 卷蓝图段后注入 writer/planner；`LedgerReconciliation` R10（计划卷数 vs 事实卷数）/R11（多卷缺蓝图）接入 `scan`（最小只读 volumes 端口，缺席/读失败不阻断）；真实 Tauri au08 第三轮扩展 PASS（writer prompt 默认分支收束段）。R10/R11 finding 真实触发验收待补（2026-10-23 已补，见下条）。
- 2026-10-22 — **CP4 完整消费面落地**：structured_chapters 卷键 + ContextAssembler 透传；`WorkSkeleton.volume_blueprint_section/3` 注入 planner/prose 上下文（carry 登记门）；`WritingCoordinate.volume_ref`；`ChapterMissionInputs` 卷材料；`chapter_read` 探索面；`VolumeBlueprint.design_ref/1` 形状（不接五笔账）。真实 Tauri au08 扩展 PASS：writer prompt 恰一份卷蓝图段、坐标 volume_ref == TOC 当前卷 id。
- 2026-10-22 — **CP1+CP2+CP4-lite 落地**：`volumes.blueprint` map 列 + enum codegen；`VolumeBlueprint` 归一/渲染；`ChapterPlanParser.parse_with_volumes/1`（卷蓝图行先于章块抽取、单行、按 `(work_id,seq)` 物化、改名不重复建卷）；`WorkSkeleton.volume_directive/1` 多卷时增补卷蓝图行指令；`insert_volume` 状态修复（计划物化 PLANNED / 正文规范单卷 COMPLETED）；TOC 卷节点暴露 blueprint；档案大纲卷蓝图只读可见。CP3（开新卷动作）、CP5（卷级收束/负债规则）、CP4 完整消费面与真实页面验收仍未做，见 ADR-0028 enforcement_gaps。
- 2026-10-22 — 初版 Frozen（CP0）：作者开工授权按 §9 默认拍板；E14-E17 最小槽冻结；卷身份/章引用/状态修复/收紧优先级/退化等价等 8 条不变量；CP0-CP5 路线。来源为 B11 侦察（2026-10-22，证据见 slice 档 §0）。

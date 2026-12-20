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

**最新结构方向（2026-12-09 作者确认）**：见本节末《作品结构位置与创作资产》。卷、章、场位置与可挂接的实际内容对象分离，明确空位置可以独立存在。下文早期实际对象序号、插入槽草案及 §2.2/§5 的历史身份/归属规则保留为此前设计和验收证据；与新方向冲突处以最新方向为准，实施前仍须完成 CP0 具体契约及数据切换评审，不宣称已经实现。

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
| volume_plan:<id> | 全书大纲中的一卷分章规划。可先于目录存在，按规划节点读取，不能拿来定位真实卷章或写正文 |
| volume:<id> / chapter:<id> | 现稳定卷章主键；volume_blueprint:<id> 表示该卷设计材料，章设计与正文共享章身份但材料类型不同 |
| plot_point:<id> / revelation:<id> / scene_plan:<id> | 34 §4.3 的实际独立持久规划条目；作品及父容器不可混绑，不以标题/序位作为身份 |
| call_id / observation:<call_id> | 现实际原生交换身份及真实 observation；以 canonical 的 run_id/run_sequence、call_id 和实际 provider_call_ref 回查，不另建请求 ID；不能以猜中 ref 或相同文字代替实际读取 |
| artifact_id / source_tool_result_ref | 现候选唯一身份，真实闭合工具交换、来源 turn/session 与 Interaction 持久绑定；同候选目标的变化项按 (artifact_id,target_ref) 唯一定位，无独立裁决需求不再建 item 表或 ID |
| action_id / decision_ref | 现作者动作及已提交 Interaction 决议，不能由模型生成/自采纳；重传不重复写入，历史事实不自动成为当前设计 |
| 工具 schema_version / 候选 payload.schema_version | 真实采用的工具契约及持久候选解释形态，不等于材料版本；沿 RequestIR.tool_call_block 的现版本字段，拟 propose_outline/v2；已实施卷章档案读取 read_archive/v2，新增 outline/target_ref 时推进至 read_archive/v3；若原文登记入口改变同批明确其实际版本。由实际工具定义与实际发送请求派生，不由模型填、不使用默认 tools/v1 掩盖新语义。候选独立读取须带 app 生成的 outline-candidate/v2，旧记录保持原版本/未知，不补写历史 |

已有对象 ref 可以由模型从本次实际供应的材料选择，APP 分配所有新身份（主线规划单例除外，按真实 Work 派生）。候选的所有拟创建卷/章与规划条目 UUID 在闭合交换提交前产生，并在既有 artifact payload 原子持久保存；失败未提交不产生可回查候选。候选中的新 ref 只表示明确拟创建的对象，不授予正式设计/目录读取资格；作者采纳以同一 ID 实际物化，不再分配替代 ID。后续修改引用正式采纳的 ref；若候选尚未采纳或已舍弃，不能借其拟创建身份操作 canon。无必要新 ID 不造，实际身份来自现 owner。

**整卷大纲的作用域。** [整卷一次确认](VS-04-adoption-boundary-contract-pack.md#统一创作决策交互与生命周期)沿用 `propose_outline`。独立的 `volume_plan` 在 `main_outline.volume_plans` 内写一项设计。外层标题仅标识本次交付，卷名和有序章纲由规划自身保存。完整稿提供卷名与章纲，修改正式规划还须指定已读取的目标。修订尚未采用的稿件须引用本会话实际交付的原稿，按该稿从 1 开始的序号提交改动。应用以上版及已发送手改为底稿保留其余内容。序号仅对这一稿有效，不派生目录、正式章号或正文。整卷需要一次确认时在 `volume_plan` 内提供 `after_answer`，由同一事务交付和登记。作者手改随本题答复或主对话显式引用传递，讨论不写作品。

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

**工具版本与实际入口**：2026-12-09 读取前置检查点已修改现 RequestIR.Tools.schema_version、AuthoringAgent 的实际 call block 构造及当时 RequestIR.append_assistant_result，由 actual_request.tools 中真实定义读取契约版本。2026-12-10 后者已退役；现役执行与直接 adapter 验证共同使用 ToolCalls.blocks/3。read_archive/v2 当前仅标识已实现的卷章目录/归属读口（旧工具入参保持不变）；下一纵切实际开放 outline/target_ref 时改为 read_archive/v3；propose_outline/v2、outline-candidate/v2、原文登记入口变更的版本仍按本节候选实施，不能把未开放能力标成已实现版本。实际定义存在但原未声明版本的现工具沿 tools/v1，未找到实际定义返回未知，不造版本 registry，不改 provider 原有 schema 传输。严格编译及不启库的 RequestIR 直接测试通过；原生真实请求和历史持久回查仍待纵切验收。若后续插入/移动实际公开扩展 schema，在同一工具定义及 call block 上推进版本，不平行保留旧写入口。

当前 register_author_content 的 outline 入口共享 exec_propose、直接标 author_verbatim，不能证明真实原文来源。结构化提炼通过 propose_outline 正常提案；尚无合法原文来源绑定时，对该 outline 原样登记明确返回可纠正说明，保留作者原文，不暗中改写、转提案或报成功，Q3C 独立原文义务不被代签。APP 不以词表/额外模型轮猜普通自然语言授权；有明确结构化作用域时沿真实 owner 核定。模型是否正确选择纯规划或明确结构操作由真实语义验收，APP 确定性保证纯设计无结构副作用、结构写入仅发生于作者实际采纳明确预览的合法操作。

**CP1-A 首批实际实现（2026-12-09）**：现 propose_outline/v2、outline-candidate/v2、read_archive/v3、register_author_content/v2 已按本节有限语义接入原统一 Agent；Outline 纯业务 owner 与 WorkArchiveRepo 同源设计/目录快照、现候选事务及 AdoptionRepository 明确写入消费同一身份和基线。真实采纳前重放归一操作并核 basis；实际新 UUID 沿候选保存后物化，原 author_action/Interaction 保存效果与前后版本。旧无新契约的候选只保留舍弃资格，chapter_plan 写入退役；未能证明原文来源时明确拒绝大纲原样登记，结构提炼走 propose_outline。作者档案与候选卡已接入同一实际设计/预览，旧章号不再靠下标猜测。严格编译、无库直接测试与前端检查已通过；2026-12-09 原 dev SQL Sandbox 隔离集成3/3通过，真实候选、节点身份/版本/来源、明确12章、章纲修订与正文保持、旧候选及过期基线拒绝均有证据。独立事务中效果写入后的故障回滚、跨重启及真实桌面/模型验收仍未闭环，不将局部集成状态代签 CP1。当前新章位置只开放合法尾部 last，章间插入/移动/改名/正式空章纠错以及正文 create 的统一结构边界仍按下节及 B93 紧接完成。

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

**CP1-A② 现役实现（2026-12-09）**：实际 propose_outline/v3 与 outline-candidate/v3 已接入同一 Outline/采纳事务；章 create 明确 title/position，update 可仅 title 或 position；first/last 不带锚点，before/after 绑定目标卷实际已有章，按输入操作顺序计算全书连续 seq。结构 basis 依赖完整实际目录及其版本；只有实际设计变化才另核 owner 基线。候选、工具回执及正式裁决共享持久 structure_changes 全部实际 before/after；只改 seq/title 不刷新原规划来源，不改写正文。实际唯一索引冲突由同一 immediate 事务中的临时正整数位置和最终写入解决，无新 writer。对新建/明确改名时带分隔符的显式「第N章」序号前缀，领域返回 chapter_title_contains_position 及可纠正说明，不静默剥除；存量标题保持原作者文本，不能因移动改名。前端显示当前 v3 预览及原 v2 历史预览；旧候选无当前契约不允许重放。当前对话改名已实现，直接目录改名 UI 尚未实现。41 项无库直接、6 项真实 dev 集成（包括重排阶段中途故障独立回滚）、107 项前端测试及严格编译/架构检查通过；新版实际原生交互及全量门禁仍未执行。跨卷移动、非空章删除、正式空章纠错及正文 create 的统一结构边界不由当前局部验收代签。

**2026-12-09 作者确认的系统性收敛裁决（取代前述针对性实现边界）**：以 [08 §5](../08-novel-element-model.md#5-三态与对账)、[21 §6](../domain/21-novel-object-model.md#6-主结构链) 及 [模块边界 §3.2.6](../../coding-standards/03-module-boundaries.md#326-app-内业务模块化组件化与组合优先2026-12-09-作者确认) 为准。创作设计、实际结构、正文实现、进度事实为相互关联但独立变化的领域职责。不是新增四套运行框架或表。现 work/volume/chapter/scene/draft 权威记录、真实稳定身份与原 author_action 事务保持。

| 完整责任 | 统一语义 | 现阶段落实 |
|---|---|---|
| 作品结构 | 实际对象身份、归属、名称、阅读顺序、进入/退出结构；整体目录合法性 | 卷章的创建、已有章属性修改、卷内位置变更及组合；其他卷章移动与移除须按同一责任扩展，不增加独立 writer |
| 创作设计 | 原 main_outline、蓝图、章场规划的字段与节点语义、独立持久来源 | 规划操作不决定正式结构；可与结构变更组合，不因改名或被动换号刷新设计来源 |
| 正文 | 真实场/稿、正文修订及来源 | 新章首稿必须组合结构创建能力，已有章写作沿稳定身份及正文基线，不使正文写口成为独立结构 writer |
| 进度和读取 | 从实际结构/正文/设计按需派生、材料真实版本与位置资格 | 原阅读/档案/RequestIR/账本 owner；历史不重写，不建第二份目录或进度真源 |

实现优先以作品级结构纯组件承担全书连续、身份/归属和位置不变量及实际差异；已有 Chapter 无生产消费者且旧规则允许缺号，不能保留冲突规则。结构持久组件在现作者采纳事务内应用实际最终结构，处理 SQLite 唯一序号及必要临时位置；不独立提交。大纲用例组合结构操作与设计操作；正文新章同样组合结构创建与正文写入。现唯一作者裁决、真实候选/来源及拒绝/回滚机制保留。读取同一实际表/身份及真实版本，不让模型 schema 或前端负责排序。现有工具协议是适配入口而非领域边界；先保持已实现的合法组合语义，待确认新章正文候选的稳定父级/拟新身份、实际依赖与多份未采纳候选的并行语义后同一契约收口，不以兼容旧写入旁路为目标。

名称和位置独立：名称是作者可表达的非空文字（允许实际标题本身包含数字、章字或「第N章」）；章号仅由实际结构派生。撤销此前 `chapter_title_contains_position` 正则拒绝，不清洗存量标题、不根据文字判断或更新结构身份。模型应分别表达名称与位置，语义越界通过真实候选预览、作者裁决与独立模型语义验收揭示；不把标题文字模式当结构不变量。移除、归属迁移、归档恢复及章号关联影响按对象生命周期/实际关联消费者核定，非空章删除不在当前授权；不为假想状态增加通用引擎。当前 dev 只读核实 5 卷/45章无归档和章号缺口，不推断其他库或将现数据当设计标准。

**正文创建与连续候选的统一位置合同（2026-12-09 组件化纠偏续，历史评审稿，已由下节新结构方向取代，禁止按此冻结新实现）**：承接 B91 的实际独立交付、B25/B30 稳定身份、B87/B94 实际材料及 VS-04 真实裁决。不把未来章的候选等同正式目录，也不因统一结构 writer 强制模型等作者采纳才能继续生成。已有章正文目标使用实际 chapter_id；新章正文与结构创建组合，同一纯 WorkStructure/现 writer 计算归属和位置，不通过 chapter_seq 查询/创建/upsert。

模型 `propose_prose` 的新章目标使用 `new_chapter`，含 title、真实 volume_ref 或明确拟开新卷的 new_volume_title（二选一），及同结构语义 position（first/last/before/after、真实 anchor_ref）；已有章目标使用 chapter_id，不混填新章目标。以下示例仅为协议，ID 非实际作品：
```json
{"mode":"create","new_chapter":{"title":"雨中来客","volume_ref":"volume:V","position":{"kind":"after","anchor_ref":"chapter:C2"}},"body":"正文"}
```
```json
{"mode":"create","new_chapter":{"title":"开篇","new_volume_title":"第一卷","position":{"kind":"first"}},"body":"正文"}
```
APP 在候选提交前分配拟创建 chapter_id（拟开卷时同样分配 volume_id），保存原候选 payload 的 `schema_version=prose-candidate/v2`、chapter_id/chapter_title/chapter_seq（预览派生值）、placement（volume_id、left_id/right_id 两侧真实同卷相邻身份，null 为边界；新卷的 title/seq；真实基线来源）。拟建 ID 只存在已持久候选，不是正式档案身份；采纳必须用同一 ID。候选生成基于实际完整结构材料；当前真空书可沿现缺席例外。读版本用于材料资格，写入基线为真实插入槽及预览位置，不以整书版本相等阻断多候选逐项采纳。APP 事务核定同作品真实父级、相邻身份、最终派生全书章号与拟定效果一致；不允许按现号改绑另一个对象，不因额外内容偷偷移动槽位，不自动补缺章。任一不成立候选不写入、保留待裁决；正文写入、实际结构和裁决同一事务。作者舍弃不物化。

B91 实际需要连续生成多份候选。首次候选的真实闭合观察回执提供 `proposed_chapter`（同一拟建章/卷身份、位置、预览章号和候选来源），不授正式读材料资格。后继新章可在真实供应的前一份候选之后接续：position.kind=after、anchor_ref 为该候选拟建章 ID、volume_ref 为其同一拟建/已有卷 ID。应用从本次实际供应的 proposal receipt 和同作品现持久候选记录核对身份/位置，不从数字、标题、隐藏历史猜测；记录前置 artifact ref/observation ref，在同一语义下派生新的 left_id、原 right_id 和预览章号+1。候选可以独立生成/交付/舍弃；正式采纳时前置章必须以相同 ID、父级及实际槽位成立（包括拟开卷已物化）。缺前置时明确依赖尚未成立，不能自动采纳前置、重排原有正文、占号、补造或转写其他章。已采纳前置后允许后续同槽位候选正常采纳；不需要全部候选共享全局版本或另建依赖图、候选目录表。另一份同槽位候选先被采纳、前置被舍弃、锚点移位或其他实际结构改变导致槽/预览不一致时明确失效或待重新提出；历史决议本身仍真实。未有实际供应的拟建身份不授信。真实重复创建、错作/错卷、无来源与旧章号候选均不能隐式物化。

当前 dev 只读存量：TENTATIVE 正文 create 无章ID共10份（含 B91 独立作品第4–12章9份及另1份），另有2份旧 replace 无章ID；均保留原候选和原正文、来源、裁决记录，不擅自迁移/采纳/舍弃。缺持久拟建身份与位置依据的旧候选不应直接执行新结构操作；现旧候选可回看、舍弃，作者可重新提出合法候选，不按号伪造历史基线。已有正式章的合法历史正文修订仍按实际稳定章ID及正文基线消费。工具定义及持久候选版本随真实启用变更；register_author_content 若共享正文新章语义同批推进实际版本，Q3C 原字节来源义务独立保留。模型 receipt 与作者 UI 均表达拟创建及实际依赖，不把候选生成当已完成写入。先直接验新章槽、同槽冲突、连续独立候选生成、顺序采纳/逆序拒绝和既有章修订，再真实原生验证 B91 相关行为；不代签完整非线性创作。

### 作品结构位置与创作资产（2026-12-09 最新方向）

**作者裁决及设计地位**：第一卷、第二卷、第一章及章内的场是可挂接实际创作对象的有序位置；可保留空位置，挂接、补写和移动真实卷/章/场。作者确认此方向并授权开展设计。它取代上文只以已有对象相邻关系表达结构的正文位置草案，以及“必须先物化全部章对象才有连续目录”的目标解释。下列为 CP0 的统一详细设计建议，尚未冻结具体物理 schema/wire、未实施新结构、未授权迁移真实作者数据。既有大纲设计、稳定对象身份、真实来源、作者裁决、非线性位置感知及有效验收义务全部继承。

#### 1. 两种身份、一种组织关系

| 概念 | 权威语义 | 不承担的责任 |
|---|---|---|
| 位置（slot） | 作品中经明确建立、可独立寻址的有序组织位置；有稳定 slot_id、同一作品、层级、所属真实父级、当前顺序及可空挂接 | 不是卷/章/场内容对象，不表示已有正文、文学完成或作者已确认某设计 |
| 内容对象 | 已有 Volume/Chapter/Scene 的持久 ID、作品归属、名称、对象自身设计/正文及历史引用；实际对象允许不挂接 | 不把章号、标题或挂接位置当对象身份 |
| 挂接 | slot 到相应层级内容对象的 0..1 关系；同一对象在同一作品中至多挂接一次；实际阅读树由此产生 | 不复制内容，不产生第二份权威目录；不从存在的设计/候选/稿件推断已经挂接 |

位置身份不是第一/第二/第三这样的永久编号。序号是当前列表顺序的投影，移动位置或调整其挂接都不更换任何已有对象 ID。位置只在作者明确需要建立/预留或明确创建并挂接对象时分配；两个已有位置之间的间隙、首尾锚点是可派生的操作值，不提前创建无限“插入槽”实体。不挂接的已确认对象和未采纳拟建对象也不同：前者可用原对象 ref 回查资产，后者仅属于真实候选，不进入正式资产/目录。

| 层级 | 有序位置的 owner | 可挂接对象 | 显示位置 |
|---|---|---|---|
| 卷 | 当前真实 Work | 同 work 的 Volume | 全书卷位置 1..N |
| 章 | 当前真实 Volume | 同 work 的 Chapter | 卷内位置；全书章号由可达卷按顺序展开实际章位置派生（含空章位置） |
| 场 | 当前真实 Chapter | 同 work 的 Scene | 章内场位置 1..N |

**关键选择：子级位置归实际父级内容对象，而非其当前挂接的上一级 slot。** 卷移动时卷内全部章位置及对象跟随该卷，章移动时其全部场位置/稿件随章；交换卷 A/B 的挂接不会把 A 的章遗留给 B。空卷位置未挂接 Volume 时没有真实章容器、其未来章数未知；如作者已明确规划其章位置，可先确认一个真实规划卷对象（无需已有正文），再建立其子位置。空章位置同理。暂不增加空父位置的独立子树与挂接后转移机制；若作者确需在完全未挂接的父位置下定义子结构，重新核定此取舍。已脱挂父对象的子位置及对象仍归该对象保存，但不从作品根可达，不参加正式阅读/导出/进度。arc 仍是原卷内规划单位，draft 仍由真实 scene_id 承载，不新增 arc/draft 位置层或通用树。

连续性属于**明确建立的实际位置**，而非已挂接对象的数量。第1、3、6章可有对象与正文，第2、4、5章是显式空位置；不需要创建三个无业务内容的 Chapter。空卷的未知章数不计入已知全书章位置，也不冒称后续章号已是最终出版编号。作者只说“写第7章”且目标位置尚不存在时，模型可以提出明确预留/组合创建方案，不按缺号自动补位置或章。顺序创作仍可把“建下一位置＋创建对象＋挂接”作为一次正常组合，不要求先人工建空槽。

#### 2. 完整结构能力及生命周期

| 能力 | 统一语义（卷、章、场共用，不按层级复制流程） |
|---|---|
| reserve | 在真实 owner 的首尾或已有 slot_ref 前后建立一个或多个明确空位置，APP 分配稳定 ID |
| attach / create+attach | 将同作品同层级真实未挂接对象填到明确空位置，或组合创建对象及挂接；目标已占用不覆盖、不隐式移位 |
| detach | 解开挂接，位置成为空，原对象、子结构、设计、正文及历史均保留；退出正式阅读树，不等于删除资产 |
| move slot | 移动已有位置（连同占用对象、明确绑定该位置的设计约束）；同层级 owner 内重排或按合法同作品父级转移 |
| move attachment / swap | 在明确的来源和目标位置之间移动或交换内容对象；移动到空位置使来源变空，两个已占位置须显式交换或组合处置；位置身份及顺序不变 |
| remove slot | 删除明确空位置，重新派生顺序；已占位置只能在同一明确授权组合中先脱挂，不连带删除对象 |
| edit object | 按真实内容对象 ref 修改名称、设计或正文，不是结构位置修改 |

普通插章是 reserve＋create/attach，补章是填现有空位置，换章/卷/场是调整挂接或有序位置，正式空章纠错可脱挂并按作者目标移除其空位置；不得因纠错而隐式删除非空正文或关联资产。跨卷移动章、跨章移动场时，结构归属从新挂接自然派生；原设计、场、稿的对象归属和历史证据跟随其真实 owner，不批量重写其它引用。原卷内 arc/位置依赖记忆、两章的实现摘要、后文约束等受影响的适用性按 B64/B67/B93 原责任核定，未知不冒称有效；不为重排建立新的内容版本或剧情事实。跨作品复制/搬运、拆合章场和永久删除非空资产未获本批授权；保留其独立业务边界，不预建通用关系图或删除引擎。

**正式空章确定性纠错（B93 当前纵切）**：作者从实际档案目录选择已挂接且尚无当前已采纳正文的真实章，由同一读取投影交付 `remove_empty_chapter` 可用动作；动作绑定 work、chapter、slot、owner 与 binding_revision，前端不以字数、标题、章号推断权限。确认明确说明仅脱挂该章并移除该位置，后续位置由领域重排，章对象、其设计/场/稿、原采纳及历史引用全部保留。原作者裁决 immediate 事务内定点核实际当前章与动作身份、实际可达性、当前正文及绑定，再组合现 WorkStructure 的 detach/remove_slot；不自动重绑、移除已写正文或删除资产。被动改号不导致对象身份变化。提交实际结构效果与真实作者操作回执共同成功，同一动作同一内容重传返回原裁决，不产生第二次变更；错作品、目标变化或已写正文拒绝。复用现结构持久组件与 Interaction 记录，不生成 AI 候选、不启新 Run。

位置、设计、实现及进度保持原 08/34 三态：纯全书大纲不产生 slot 或实际对象；真实规划对象可以尚无正文；空 slot 不等于已挂接但未写正文的章。原设计和正文默认随对象；若作者明确约束“该位置的剧情用途”，应真实绑定相应位置或明确顺序约束，不能悄悄改成当前占用对象的设计。先沿现设计/来源 owner 表达，不因可能存在位置设计就新增 slot 的全套大纲、正文、账本字段；需要独立持久位置设计时由真实用例核定最小承载。

#### 3. 持久承载、唯一事实及完整性（2026-12-09 复核后的推荐方案）

保留上节父级内容 owner 语义。空父位置不持有子树：若作者需要先安排其章/场位置，应显式创建并挂接真实规划父对象（尚无正文），而非创建虚假已完成对象。若真实需求是连父对象都不存在时仍安排其子树，则属于不同的组织模型，当前不假定已获确认；位置树与内容树不可混养。全书章号按当前可达、明确建立的章位置派生，遇未知空卷不得把当前编号宣称为最终出版编号。

比较：现对象 seq/parent 无法独立表示空位置；在旧字段旁增加空位表会形成双权威；一张通用 structure_slots 的 kind/owner_id/object_id 多态引用不能以普通复合外键直接保证层级，改为多个可空强类型引用亦会增加条件约束和读取复杂度；通用树/资产引擎超出固定层级需求。**修正原单表推荐，选择三个强类型关系表，一套 WorkStructure / WorkStructureRepo 语义与唯一作者裁决事务**。三表不是三套结构机制。具体 schema 评审建议：

```text
volume_slots   id, work_id,            seq, volume_id  (nullable), binding_revision
chapter_slots  id, work_id, volume_id, seq, chapter_id (nullable), binding_revision
scene_slots    id, work_id, chapter_id,seq, scene_id   (nullable), binding_revision
```

- 每表 id 为独立稳定 UUID；work_id 指向真实作品。章/场位置的 volume_id/chapter_id 为非空真实父内容对象；末尾可空字段为所挂接对象。正整数 seq 是 owner 内连续顺序，非对象身份。沿原时间字段约定，不保存全书章号或第二套关系。对外统一归一为 kind、slot_ref（slot:<kind>:<uuid>）、owner_ref、object_ref、seq 及绑定版本；kind 由类型确定，不另建 slot ID 注册表。
- 位置顺序唯一约束：volume_slots(work_id,seq)、chapter_slots(work_id,volume_id,seq)、scene_slots(work_id,chapter_id,seq)。挂接唯一约束分别为 (work_id,volume_id/chapter_id/scene_id)，占用对象可空。SQLite unique 允许多个 NULL。父对象和占用对象使用 (id,work_id) 复合引用（父内容表需相应唯一索引），work_id 引用 works，ON DELETE RESTRICT；不级联删除作者内容。真实跨作品、跨层级/重复占用由类型/外键/唯一约束兜底；正数及列表连续性、实际可达性和作者授权由原 WorkStructure 领域与事务核定，不把数据库约束冒称完整业务校验。
- binding_revision 表达实际 owner 或挂接关系变化，初始 1；挂接/脱挂/换挂/转父级时递增，阻断空→占用→再空的陈旧候选。不因其他位置插入导致本位 seq 被动变化而递增；单纯顺序调整按实际相关列表/相邻位置与材料资格重核。既有内容版本仍由原 owner 管理，不新增全局版本中心。真实变更回执及前后关系沿原 Interaction/采纳记录保存。
- SQLite 唯一约束立即生效：同一裁决事务内先为受影响位置划出未占用临时正序，再提交最终连续序；交换挂接时同一事务先释放相应占用，再写新绑定。binding_revision 按最终业务变化更新，不将中间释放解释成作者脱挂。失败完整回滚；不对外提供中间状态。空位置删除不删除内容，禁止旧数字重新绑定。
- slot 关系为归属与阅读顺序唯一权威；迁移后移除 volumes.seq、chapters.volume_id/seq、scenes.chapter_id/seq 及其旧排序索引，原内容 ID/work_id/设计/正文/draft.scene_id 保持。现有展示 seq/parent 从新关系派生；不保留旧 writer、长期双写或第二目录。脱挂资产仍可由真实对象 ID 独立查阅，不计入当前可达阅读树。

**真实工程核实（HEAD 47fbc490 + WIP，2026-12-09）**：实际 SQLite 3.54.0，现 dev 7 works/5 volumes/45 chapters/31 scenes/42 drafts；14章无场，各层序号缺口0、父级错作/缺失0。旧内容表未声明 FK，仅 chapters(work_id,seq) 有排序唯一索引。安装的 Ecto SQLite 适配器支持 composite_fk_definitions、DROP COLUMN，默认 foreign_keys on；无 Repo 启动，直接调用已编译 adapter execute_ddl 生成三个 CREATE TABLE、六个唯一索引及全部同作品复合 FK SQL 成功（未执行 DDL，父表索引/正数检查及事务失败行为仍须实测）。WorkRepo.discard 为状态更新，不将新 FK 设计为内容级联删除。

**只读等价性证据**：使用原 dev immutable 连接、查询内 CTE 将现有真实对象投影为三层位置，按 owner 内顺序派生目录。5/5 卷、45/45 章、31/31 场的现身份、归属及顺序一致；31/31 场的实际 canon 稿选择记录一致，45/45 章正文 SHA-256 一致（含空正文），合计81个实际占用位置；quick_check=ok，原文件 inode/size/mtime 不变，无 sidecar；没有建立/写入物理新表或数据库。不能据此推断未来空位、脱挂、并发和真实迁移已经通过。

**迁移方案（待授权执行）**：先核当前库及异常（归档/断链/缺序/跨作）而不是依据数字补造位置；为现有实际对象按其真实父级顺序一对一分配新 slot_id，保留原内容对象 ID、全部内容和历史引用，14个无场章仍为有对象章。先添加必要父表唯一索引及新关系、回填并在同一受控迁移事务核实对象数/归属/顺序、canon 稿 ID 和正文 hash、外键检查、历史 ref 可解析。仅在实际读写消费者全部切换且验证成立时移除旧排序/父级字段及依赖索引（现有 volumes_work_id_seq_index、chapters_volume_id_seq_index、chapters_work_id_seq_index、scenes_chapter_id_seq_index）；不修改与排序无关的数据或索引，不保留长期双写。所有变更原子失败回滚，不允许为迁移关掉外键/丢弃数据以通过。现真实作品 migration、DDL/约束反例及故障回滚仍待独立验收和明确资源授权，本轮不建 DB/worktree、不迁移。

#### 4. 真实交互、候选与材料绑定（字段评审候选）

**实际读口推荐**：复用 read_archive、WorkArchiveService 和原 Observation 供给机制，按同一真实结构快照提供 structure facet（替换旧 chapters 目录语义，不保留并行权威目录），可按实际父内容/位置 ref 有界展开卷/章/场。outline facet 保持设计材料，不另发明结构。目标编号由 APP 从当前目录解析为真实稳定 ref，章号仅展示；无对象位置不调用 read_chapter 猜正文。已挂接或已脱挂对象按真实 chapter_id 读正文/设计，明确当前可达性；读取失败、未完全读取、未建立位置与明确空位置不可混淆。示例（ID/版本为示意，非现役 wire）：

```json
{
  "slot_ref": "slot:chapter:S6",
  "owner_ref": "volume:V1",
  "object_ref": null,
  "position": {"local": 6, "chapter_seq": 6},
  "occupancy": "empty",
  "binding_revision": 1
}
```

**操作入口建议（CP0 待定稿，不先造通用 DSL）**：现 AgentTools.propose_outline 已消费结构与设计，propose_prose 的 create/append/replace_* 已有独立正文语义，AuthoringAgent.build_adoption_actions 从 artifact_id 构造通用采纳动作，ArtifactAdoptionEntrySchema.artifact_type 为字符串，AdoptionRepository.adopt_effect 为实际类型分派，前端 AdoptionCards 消费 payload/预览。由此推荐一个独立语义的 propose_structure（候选类型 structure），不是另建 agent 或第二套裁决；大纲和正文在明确组合创作意图时复用同一受限结构操作组件，不再各自定义建卷/章/场/重排规则。实际模型工具/候选/结构前后效果的版本、adoption 分派及预览在同一纵切迁移。作者直接操作可调用同一确定性业务组件而无需模型；Q3C register_author_content 的原文字节资格仍独立。

**2026-12-10 空白作品首场真实消费纠偏（P1/B93）**：实际普通作者要求写开篇时，模型将 work 下的卷位置误作章位，连续七次正文请求未交付。保留固定 work→volume→chapter→scene 及现有结构计划、身份分配、正式采纳事务。模型提出 reserve/create_attach 时必须用 `kind` 明确希望建立的位置/对象类型（volume/chapter/scene），与实际 owner 或 slot 类型核对，不允许将明确的章意图默默变成卷。`reserve.as` 是位置别名，`create_attach.as` 才是对象别名；目标章场只能绑定对应类型的对象。新提案归一化后，实际持久化的 typed slot_ref/object_ref 已表达类型，不再冗余存 kind；存储契约与模型输入有不同职责，不建立新状态或历史兼容分支。现有结构/大纲/正文复用同一准入，返回具体类型不匹配的实际依据；不由标题或关键词猜意图。真正空白作品可在同一候选明确组合三层 reserve/create_attach 与首场正文，不能要求作者掌握结构语法或先采纳不合格结构。未采纳构想并非正式文学材料，仍允许基于作者当前意图创作；实际采用的正式材料应绑定真实观察，不靠清空引用绕过。有效性以真实自然输入复验为准，不能仅以 schema 或错误次数代签。

**CP1 空白作品的开篇单稿（2026-12-16 作者确认，待实现）。** 主 Agent 根据实际读取的作品结构，明确表达在空书创作开篇的意图，提供正文及卷、章、场名称。应用核实确为空书，复用现有结构规则生成同一稿所需的卷、章、场位置与对象，分配身份并绑定引用。模型无需为这份正文手排 `reserve`、`create_attach` 或维护局部别名。保留层级、来源、版本与权限校验，不凭标题或章号猜目标。

作者在同一项中看到拟新增结构和正文。确认前不建立正式卷、章、场，确认时重新核对目标并在同一事务写入，舍弃时不留下空结构或独立卷提案。若作者已另建第一章使空书前提失效，应用反馈实际变化并阻止原计划执行，不覆盖、不自动改投其他位置。本条只覆盖空书开篇，独立规划、已有结构及后续续写按各自契约处理。

**CP1 目录方案的内部试拟（2026-12-16 作者确认，待实现）。** `propose_structure` 按 [VS-00M §14.1](VS-00M-model-interaction-request-response-contract-pack.md#141-在创作工具调用时说明用途) 区分内部试拟和独立交付，两种用途共用现有结构规则。试拟成功仅说明方案在当时的目录上通过校验，不占用位置，也不建立正式卷章场。作者需要独立目录方案时可直接交付，或引用试拟结果复核后交付，写入仍按作者确认办理。普通空书开篇仍可一次交稿，无需先试拟或另交目录。

**CP1 独立目录规划按创作意图操作（2026-12-16 作者确认，待实现）。** 例如在空书中新增第一卷《迷雾》，主 Agent 只需表达一次新增意图。应用核实实际目录，沿用现有结构规则准备卷位、卷对象与挂接关系，预览完整效果。按用途试拟或交付，作者确认后才正式写入。仅预留空位、填入已有空位、移动章节或交换顺序等仍能独立表达。只预留时不建内容对象，填已有空位时不新增位置，应用不替模型选择目标或改变操作意图。

**CP1 正文与内部目录试拟（2026-12-16 作者确认，待实现）。** 正文交付不直接引用内部目录试拟结果。试拟引用不能充当正式父级、章位或共同预留提案。空书开篇按实际目录和本稿目标准备卷章场。已有正式位置和已独立交付的共同空章预留仍按各自的资格与依赖规则核实。

**CP1 结构提案的模型可见引用（2026-12-16 作者确认，待实现）。** 按 [VS-00M §6.3](VS-00M-model-interaction-request-response-contract-pack.md#63-r07-原始工具接收结果回执与执行事实实施前裁决) 提供当前可用的引用。单独拟建第一卷时，模型可见提案引用、卷名、位置预览与待确认状态，应用内部保留拟建卷与卷位的身份。正式建卷成功后才向模型提供可作正式父级的卷引用。确有共同空章预留等跨提案用途时保留所需引用及原有依赖校验。

**CP1 共同预留中的章位选择（2026-12-16 作者确认，待实现）。** 已交付、待确认的共同预留提案中，每个可供拟稿的空章位都附有可辨识的位置说明及一个引用。主 Agent 选择目标章位，调用 `propose_prose` 时只用该引用定位，无需另传所属提案编号。应用还原并核实实际提案、原回执、章位、版本和依赖关系。仅拟建卷的提案不提供章位引用。目录方案确认前允许准备正文，正式写入仍须共同预留已获采纳且该位置仍然有效，不自动采纳前置方案。本条调整模型入参，保留原有内部身份与业务校验。

**CP1 同卷顺序续写新章（2026-12-16 作者确认，待实现）。** 主 Agent 指定已读取的前章真实引用，表达在同卷紧接该章新建下一章的意图，并提供章名、场名和正文。应用按实际目录核实前章归属及其后可用的位置，为本稿生成新章和场的计划并分配引用。模型无需编排结构操作或为新章、场指定局部别名。取材与写入位置分开，取材用的章节可以有多章，不能据此推断写入目标。

作者在同一项中看到位置、拟新增章场和正文。确认前不建立正式章场，确认时复核并在同一事务写入，舍弃不留空结构。若该位置已有下一章，或目录变化使计划失效，应用反馈实际结构并停止原计划，不自动插入、覆盖或改投其他位置。本条只覆盖同卷顺序新增，已有空章、新卷开篇和章间插入见下文。

**CP1 已有空章的首场正文（2026-12-16 作者确认，2026-12-20 已实现）。** 已建立且挂接的真实章节尚无场景和正文时，主 Agent 读取该章，在交稿时指定真实章节引用和读取版本，提供场名与正文。场景如何划分、写什么由模型按作者意图决定。本例仅处理一场，不限制一章的场数。应用核实章节身份、版本及空章状态，在该章内拟建首场并绑定正文，无需模型编排位置操作。保留原章身份、章名、章纲和目录位置。仅该章的归属路径（含挂接版本）与空场序列可由同一次读章证明，不能用来新建章节或调整目录。仅有章纲或尚未挂接章节的空位置不适用。

作者在同一项中看到已有章节、拟新增场景及正文。确认时复核并在同一事务写入，舍弃不留新场景。若已新增场景、写入正文或目标版本失效，停止原计划并反馈实际变化，不覆盖、不另建章节。

**CP1 开新卷并交付首章正文（2026-12-16 作者确认，待实现）。** 作者明确要求接着已有卷开新卷并写下一章时，主 Agent 根据实际目录指定前卷真实引用，提供拟开的卷名、章名、场名和正文。在同一份正文稿中交付这些内容，应用核实前卷和新卷位置，复用已有结构规则准备卷、章、场及其绑定。不单独提交建卷提案，不将未采纳的卷当成正式父级。作者仅要求独立规划或建卷时仍沿用对应流程。

同一道写入确认题展示新卷位置、卷名、章名、场名及完整正文，沿用确认、修改后确认、舍弃、继续讨论四项操作。手改可在原位置进行，继续讨论保留手改。确认时复核并在同一事务写入，确认前不建立正式结构，舍弃不留下空卷、章、场或独立待办。若原定位置已被占用，应用反馈实际目录并停止原计划，不重复建卷或改投已有卷。

**CP1 在指定的两章之间插入新章（2026-12-16 作者确认，待实现）。** 作者明确要求在同卷相邻的两章之间插入一章时，主 Agent 读取目录并核对前后文，交稿时指明前、后两章真实引用和先后关系，提供章名、场名与正文。应用核实两章同卷、顺序正确且位置直接相邻。两章引用表达作者指定的边界，应用将其解析为现有位置操作，计算受影响的章号。模型无需编排结构操作或填写新章号。中间已留空位时不能按相邻章插入，也不自动改为填空。

在同一道写入确认题中展示新章位置、章名、场名、完整正文和受影响的目录顺序。确认前不调整正式目录，确认时复核并在同一事务写入，保留原章节身份、正文、章纲和关联。舍弃不改目录。若交稿或确认时两章已不相邻、顺序或归属改变，停止原计划并反馈最新目录，不退化为仅凭一侧插入。

**CP1 位置补正与原目标核对（2026-12-16 作者确认，待实现）。** 例如在《空票》和《回声》间插章，原调用漏传后章引用时，主 Agent 可按 [VS-00M §14.1](VS-00M-model-interaction-request-response-contract-pack.md#141-在创作工具调用时说明用途) 引用原调用补交后章。应用对照原请求的定位依据及当前目录，确认仍是原定的同卷相邻两章。无法核实、改指其他章节或两章已不相邻时，不得借补正交付原稿。

**CP1 填补已预留的空章位（2026-12-16 作者确认，待实现）。** 目录中已有正式章位、尚未挂接章节时，主 Agent 读取该位置，按实际前后文创作，在交稿时指定真实空章位引用，提供章名、场名和正文。应用核实该位置的归属、绑定版本、空置状态及本次位置依据，复用现有结构操作，拟在原位建章、在该章内建场并绑定正文。无需模型手排操作或分配局部引用。不新增章位，不改变后续章号。已有章节但无正文、仅有未采纳预留提案的情况各按原有目标处理。

作者在同一项中看到要填的原位置、章名、场名和完整正文。确认前不占用章位，确认时复核并在同一事务写入。舍弃保留原空位。若该位置已被占用或作者指定的位置条件失效，停止原计划并反馈实际变化，不覆盖、不插章、不改投其他空位。

结构 proposal 的最小输入为按明确顺序排列的 operations，op 为封闭业务集合，而不是任意 JSON patch 或通用树。reserve 指明真实 owner_ref 与 first/last/before/after（后两者需实际 anchor_slot_ref），建立所需显式空位；attach 指明空 slot_ref 与同作未挂接 object_ref；create_attach 由 APP 创建真实对象及挂接，模型仅给合法内容属性；detach 明确当前占用；move_slot 指明目标 owner/相对位置；move_attachment、swap_attachments 明确来源/目标 slot；remove_slot 仅明确空位。批量 reserve/create+attach 的同候选内局部引用仅用于已经明确拟建的结构/对象（可用局部 as key，由 APP 归一并在候选持久前分配真实 UUID），不得作为正式事实或绕过前置，不建独立候选依赖调度器。新建父对象及子位置组合沿相同操作语义；没有真实位置/父级不能按数字生成隐式结构。示例：

```json
{"operations":[{"op":"reserve","kind":"chapter","owner_ref":"volume:V1","position":{"kind":"after","anchor_slot_ref":"slot:chapter:S5"},"as":"next"},{"op":"create_attach","kind":"chapter","slot_ref":"local:next","object":{"title":"终局前夜"}}]}
```

```json
{"operations":[{"op":"swap_attachments","first_slot_ref":"slot:chapter:S2","second_slot_ref":"slot:chapter:S3"}]}
```

正文 create 区分已有 chapter_id 与真实空 chapter slot_ref；新章仅有新位置时组合上面的 reserve/create_attach，再绑定该拟建对象写正文。场的必要创建同一组件执行，已存在章/场正文的 append/replace_* 继续原实际 ID、base_hash 和精确片段引用，不以 seq 定位写入。示意：{"mode":"create","slot_ref":"slot:chapter:S6","chapter_title":"终局前夜","body":"正文"}。APP 在候选持久前分配新对象/位置 ID，绑定真实作用域、观察/目标资格及必要前提；空位绑定 revision、实际 owner/occupant 和必要位置锚点来源不由模型伪造。已有合法创作授权下同一候选原子执行明确结构+设计+正文，propose_outline 纯设计不创建位置。现有已采纳候选、合法正文修订和真实历史证据均不重写；无身份纯数字旧候选可回看/舍弃/按真实新目标重新提出，不自动变成新结构候选。

**候选有效性**：仅其他位置新增或重排造成显示号变化，不必使独立空位候选失效；需核所引用的真实 slot/对象、绑定版本、owner、预期占用与实际材料、作者目标语义。明确 ordinal 目标已变、真实顺序/邻接或前后文约束变化影响意图时，必须重新核定，不暗改目标。真实 S3..S12 已建立时，各候选可独立填空（例如先填 S7），无需机械等待第3章；未采纳的内容不构成已实现情节。拟建位置前置未成立时仅说明真实依赖，不能偷写、自动采纳其他候选或冒充当前事实。现 receipt 保存真实 slot/object ref、来源、实际 before/after、派生显示号与失败原因；用户裁决与效果同事务。禁止将整个 work revision 用作所有独立空位的唯一失效条件。before/after 是相对已有 slot 的值语义，不恢复 ChapterPlacement、邻接章 ID + 原编号相等或另一套持久位置引擎。

#### 5. 责任组合与退出条件

- Domain：复用 WorkStructure 作为固定三层有序位置、挂接和合法结构变换的纯业务 owner；创作设计继续 Outline，候选组合继续 OutlineProposal 或现正文组合边界。只抽真正独立变化且有消费的组件，不为每一层/每种操作复制算法。当前未接入的 ChapterPlacement 不保留平行机制。
- Persistence：复用 WorkStructureRepo 成为实际 slot 读取/变更组件（现 TOC/档案读投影由各既有 owner 消费），AdoptionRepository 保持唯一作者决议事务；现 ensure_default_scene 独立创建场、正文按 seq 创建/定位、旧结构写口和字段在同一纵切迁入/退役，正文版本及真实 scene/draft 选择保持。不为用户内容复制目录或全书正文。
- Application/Common/Web：原真实 RequestIR/Observation/作者目标、材料资格和历史证据机制不重做；在实际需要写作位置时从同一真实结构快照区分 slot、对象、候选、已挂接/有正文/未知；作者侧复用档案、阅读及原生工作台的合法动作和实际候选预览。B91 阅读位置归作者仍成立。不能只提供一个 UI 结构编辑器或仅模型提示。
- 独立判据：① 卷三位置交换 A/C，A 的完整子位置、章/场/稿/设计与历史均跟随，所有已有内容 ID 保持；② 建6章位置仅填1/3/6（其它真实为空，无新增虚假章），先写6再补2，剩余空位/后文证据与真实目录一致；③ 章3改名/换位、跨卷章移位、章内场重排时原对象及稿 ID/正文 hash 不变、当前读/导出/摘要与位置资格正确；④ 脱挂保留资产、移除空位置不删正文、明确重挂/交换、错作/错层/重复占用/非法父级/已删位置拒绝；⑤ 同一真实空位两候选只能一次合法填充，已预留独立位置可任意顺序填，未成立拟建位置不偷写，组合中途故障全部回滚，重传不重复挂接；⑥ 空位置、已挂接未写、部分正文、已确认完成、脱挂、待采纳、未知分别可读；只改变顺序不冒称改正文，作者和模型实际前后位置同源、历史回执不倒写。⑦ 原真实结构迁移前后同对象/内容/引用/当前顺序，所有现役读写消费切换，无双轨。沿 B93 原 CP2–CP4 完成生成前共同位置、B91 连续交付及真实语义/Tauri验收，不以本设计或旧测试代签。

**CP1-A① 实施检查点（2026-12-09）**：作者确认开始，现 WorkStructure 统一入口内的 Order 共享有序列表能力，Slots 实现新三层关系、完整结构不变量、显式组合操作、局部绑定版本与最终差异、根可达目录；内部 slot ref={:slot,kind,id} 与内容 ref={kind,id} 严格区分，绑定带真实 work_id，不因被动序号改变失效。空父不虚构子容器、脱挂子结构不进入正式阅读树、空卷导致后续章号显示为未完全确定；设计内容随实际对象。11个新直接场景及现有定向回归共60/60通过，严格编译/架构检查通过。当前纯领域 API 尚未接入新版物理关系及现役候选/采纳/读投影；原有seq生产消费者在协调切换前仍保留，禁止构造虚假slot身份或长期双writer。未添加启动时自动迁移、未执行DDL/真实数据迁移；后续按 B93 CP1-A②/CP1-B 协同完成全部权威读写切换，真实材料/作者授权与运行/事务验收不由本检查点代签。

**CP1-A② 持久化实现检查点（2026-12-09）**：三类强类型 Ecto schema 与原 WorkStructureRepo 的实际 slot_snapshot/slot_directory/apply_slots 已编译；内部 SlotStore 统一关系映射、原事务内写入顺序及回读核定，先释放实际排序/占用冲突，临时更新不增加绑定版本，不独立提交或重写原内容。一次性迁移源码位于 priv/repo/b93_structure_slot_cutover.exs，尚未进入自动执行 migrations 目录；正式切换后移动此一源码并同步直接测试入口，不设长期双写。实际 up 要求事务和 FK on，plan 先核旧归属/顺序后逐对象建立真实独立槽位，迁移回填核对、保留列内容摘要、外键检查后退役旧结构列。67项无库直接回归通过，实际 plan 只读处理现 dev 81位置/45章正文hash一致；未执行 DDL、真实迁移/写入事务、约束或原生验收。现实际模型/作者动作及各读投影仍须协调接入新写口并移除旧结构接口，当前不能代签物理数据库或产品能力已生效。原真实数据与历史证据保持。

**CP1-A② 结构提案消费者实现检查点（2026-12-09）**：StructureProposal 已实现规范化结构候选、APP 拟建 slot/object ID、本候选局部引用、真实局部绑定/祖先与受影响 owner 排序基线、重放及实际 slot before/after/对象效果；StructureMaterial/StructureTool 使用 WorkStructureRepo 实际结构快照、原档案分页与 ArchiveReadBasis（原 OutlineTool 共同消费），仅真实已供应完整当前材料可提案。AgentTools 新读/提案 dispatch 依本次实际 read_archive/v4/propose_structure/v1 定义，原工具目录暂不发布，完整消费者/迁移切换后统一发布。现 AdoptionRepository 新 structure-candidate/v1 类型走原作者动作及同一事务，WorkStructureRepo.adopt_structure 共用 SlotStore 写入/回读并保存真实 adopted_effect；现 AdoptionCards 消费应用预览及实际采纳效果。73项无库/108项前端与编译/架构检查通过；尚无新版物理DB写入、迁移、实际 provider/Tauri证据。现大纲正文以及目录、正文阅读、搜索、摘要、导出等旧字段消费者仍需一次协调切换，不能因此代签新模式产品可用或保留两套长期目录。

**CP1-B 核心读取消费者切换检查点（2026-12-09）**：ReadingProjectionRepo 的现役目录/正文读取已改为真实 slot_snapshot/slot_directory，统一同次快照和实际已采纳稿件/当前摘要资格，删除旧对象序号及父级正文查询。ProseSearchRepo/ChapterSummaryRepo 断供扫描/ExportService 复用该同源正文，导出不再逐章分次读；现档案/阅读及 read_chapter/search_prose 结构材料消费真实 slot、对象身份、占用及当前章号资格，空位不产生正文对象，脱挂资产可定点读但不进入可达阅读树。75项无库/108项前端、严格编译/架构检查通过，实际数据库文件未改动。尚未切换全部大纲/正文写入、统计及其余位置消费者，暂存迁移未激活；当前工作树不得启动正常创作，待完整协调切换再验证真实迁移、约束、作者裁决、模型及原生界面。

**CP1-A② 大纲/正文写入代码切换检查点（2026-12-09）**：propose_outline/v4 / outline-candidate/v4 将独立对象设计 `designs` 和明确结构组合 `structure.operations` 分开，纯设计不建位置，组合候选统一走 StructureProposal/WorkStructureRepo；对象改名归 rename_object，既不改占用也不重排。propose_prose/v2 / prose-candidate/v2 的 create 必须指向明确章/场 ref 或同候选明确拟建的章/场 local_ref；实际结构基线及已有章正文读取版本、真实 observation_refs/正文基线分别核资格，拟建 ID 随候选保存，采纳在原同一事务中重放结构并写正文至指定场，不以序号创建或自动选默认场。register_author_content/v3 同样进入明确身份创建链路；现有真实身份和正文基线的修订保留原读/替换语义。旧创建候选不能按新语义擅自采纳，历史内容/裁决保持。新组合结构预览与正文编辑分开。旧 WorkStructure 对象序号算法、WorkStructureRepo 独立旧写入口及生产对象 schema 旧序号/父级字段已经退役。定向77/77、前端109/109及严格编译/架构检查通过；真实DB未迁移，旧物理列仍存在。剩余作品统计/共同位置、真实集成测试夹具与工具目录协调启用未完成，实际数据库事务及原生验收不得代签。

**CP1-B 统计与实际工具目录检查点（2026-12-09）**：当前可达阅读树统计由原 WorkArchiveRepo 消费统一 ReadingProjectionRepo；卷章计数区分已挂接对象/已建立位置/未知空卷，正文按当前实际场稿而非全部已采纳历史行统计。位置元数据使用同一当前稿窗口选择，读取当前稿非空标记而非加载全书正文。AgentTools 源码目录统一 read_archive/v4/propose_structure/v1；structure 为结构操作材料，chapters 为同一真实位置关系的正文覆盖/定点前后关系投影，outline 为独立对象设计，三者职责不同、没有第二结构权威。旧最后卷坐标回退及无消费者旧值对象/频道已退役；未有真正目标时保持未绑定。88项无库/109项前端及原 dev 只读SQL31/31选稿一致通过；未执行物理迁移或新表查询、未启动应用/实模。旧DB集成夹具、真实事务及 B93 CP2/CP3 生成前共同目标绑定、原生验收仍需完成。

**迁移前 Review 收敛建议（2026-12-09，作者要求不保留历史包袱）**：B91 同一 Run 连续独立交付及真实作者采纳义务保留，旧按章号独立建章不是目标。实际已建立10个空章位的独立候选全部逆序重放成功；同一未预留父级的两个尾部 reserve 候选则在前者采纳后发生结构基线冲突。推荐已有位置直接填，明确连续范围但未建位置时先形成一份明确预留提案，后续正文按真实已供应的不同拟建 slot 独立交付；共同结构前提真实成立才采纳正文，不迫使模型等待采纳才能生成，不以逐章正文作为结构前置，不建通用依赖图/调度或第二目录。单一新章仍可同一明确组合创建。此为待实施建议，实际拟建引用资格/真实作者裁决与连续交付仍需验证。局部实际创作来源/目标发生相关变化须重核，不以全目录变化或历史协议强制失效。历史旧执行协议、兼容层、无真实消费者的旧机制/测试按项目画像直接退役，真实作者数据、候选原件及裁决只读保全，不猜造新身份。现已删除五个无生产消费者的旧摘要读口/全书扫描，保留正文版本合格摘要、状态事务与现有实际维护；后续仅接受影响正文的真实维护，不建新扫描框架。详细 REV 处置、实证及迁移门禁归 B93 最新复核段，未执行物理迁移。

**共同结构前置实现检查点（2026-12-09）**：明确范围的独立正文候选共用真实已交付的结构预留提案而非逐章依赖。现 propose_prose/v2 create 的 reservation_ref 绑定本次实际供应的结构候选回执、同作同会话源身份及实际持久提案；仅对明确拟建空章位置作瞬时重放并准备该章/场的正常结构组合，保留稳定身份和共同前提，绝不把拟建目录当正式。正文采纳在原裁决事务先核共同结构已真实 ACCEPTED，再按当前实际局部槽位/祖先和正文基线执行；不自动采纳前置，不要求其他正文先采纳。已裁决结构需读取当前事实后正常提出。10份候选在共同前提未成立时独立准备、成立后逆序重放已通过合成直接产品验证，真实持久化/采纳/模型/原生验收待完成。组合大纲采纳保存重放计算的实际 preview，作者已采纳卡展示实际效果；初始请求仅作品基本身份，按需读统计/结构。89项无库/110项前端通过，未执行物理迁移；REV-02/03/04/05及真实集成门禁仍开放。

**REV-04 正文派生维护检查点（2026-12-09）**：真实结构写口在原裁决事务返回实际前后关系与变化集，ReadingProjectionRepo 从真实变动场位前后 owner 派生受影响章，复用当前稿选择和正式正文投影，按实际正文 source_hash 决定是否输出章 ID/当前版本的 summary_targets。纯结构、组合大纲、正文采纳共用同一效果与现摘要维护；仅正文变化、非空且尚无当前有效摘要的章在作者事务成功提交后调度。卷章改号/脱挂、移动空场、实际正文不变不重算，空章不生成摘要；维护前定点核实际已提交版本，生成后原 replace_if_current 再核定。无全书扫描、新表、额外调度引擎、历史正文重复回执；旧内容资产与作者数据不改。REV-03 原文来源见 UA-01/VS-00L/B93。96项无库/110项前端通过，实际数据库/维护调度/模型/原生未验，迁移仍暂缓。

**最新实施边界。** 前述已验证的纯规划、稳定对象身份、实际候选/采纳与安全写入义务保留；具体结构语义按上方最新位置契约收敛，不继续旧 ChapterPlacement/对象序号方案。先核统一持久关系、实际消费者、交互及真实数据迁移边界，再进入同一 CP1 纵切；不推迟作者当前需要的插入、重排、跳写和纠错，也不扩大至无关功能。实施顺序、独立反例与历史证据见 [B93](../../../tasks/slices/B93-nonlinear-authoring-coordinate.md)。本次为作者确认方向后的详细设计登记，不声明已实现、不授权改动真实作品。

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

> 历史冻结口径。2026-12-09 最新作者方向改为 slot 与内容对象独立身份，卷的稳定身份为 volume_id，位置及名称可变；下列旧物化/upsert/append-only 方案不作为当前实施标准，具体以本包《作品结构位置与创作资产》为准。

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

> 历史不变量保留用于解释 ADR-0028 和先前证据。2026-12-09 最新结构方向继承单一作品、唯一挂接、连续实际位置、稳定对象身份和设计/事实分离；I-VOL-1/2/3 及其 2026-11-30 连续对象序号解释由本包《作品结构位置与创作资产》替代：内容对象可脱挂，位置连续并派生章号，卷/章/场 ID 不依赖序号。I-VOL-4/5 的旧逐字节兼容及旧工具名不恢复。其余有效业务义务保留。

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

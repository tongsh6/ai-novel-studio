# B48：角色修订 no-op 与同名歧义边界

- 状态：**doing（2026-10-30 作者已确认 C04=A；CP0–CP2 完成；2026-11-13 作者选 A：先实现 CP3 native driver/evidence，再用 Splash 跑四场景；待执行）**。
- 登记日期：2026-10-27；来源：B29 主业务已完成，但实模 T2 出现 old==new no-op 候选，且“跨轮已经唯一消歧”与“同名必须澄清”相冲突。
- 上游：[B29](B29-existing-character-role-revision.md)、[B27](B27-systematic-prompt-and-intent-integration.md)、[B31](B31-author-reply-run-binding.md)。

## 1. 为什么必须先裁决

当前有两个独立问题不能混为一谈：

1. **no-op 候选**：old==new 的“角色身份修订”没有实际变化，不应成为作者需要处理的无意义候选，但是否应表现为明确幂等结果也需要定义。
2. **同名歧义**：机械地“同名必问”会误伤跨轮已经唯一解析的正确使用；完全不问又可能在真正歧义时改错角色。

B29 主业务 done 不能重开，T2 也不能记 PASS。任何硬化都不能把 no-op 当正常修订，也不能把所有同名都一律追问。

## 2. 待作者选择的契约方向

### 方案 A：普通无变化说明，保留上下文感知歧义（推荐）

- old==new 不产生 candidate/revision，不写 canon；用现有普通回复与 trace 明确说明“当前已是该状态，无需修改”，不新增结构化 no-change 回执语义。
- 同名但未唯一消歧必须询问且零写入；已经唯一消歧可继续。

### 方案 B：显式无变化业务回执

- old==new 返回可在现有 receipt/why/replay 查询的结构化无变化业务结果，不生成新 revision/candidate，不写 canon；先论证现有回执能否承载，不默认新建卡型或表。
- 只在真正歧义时询问；回执必须区分“实际修改”和“无变化”。

### 方案 C：仅收紧同名判断，暂不处理 no-op

- 先解决真实歧义误判，no-op 暂作为非阻断提示留档。
- 风险是仍可能给作者无意义候选，需要额外说明为何接受。

上述选项保留为评审材料；作者已选择 A 及普通无变化说明方向，见 §6。CP0 按该语义对齐既有文案与输出契约，不把未选的结构化业务回执带入实现。

**2026-10-28 补充（尚待裁决）**：推荐 A 的最小产品效果；B 的额外价值是可查询的结构化“无变化”业务记录，只有真实消费者需要时采用。状态已经满足的 no-op 与重复提交同一请求的幂等是两个问题；两方案都必须保留原请求幂等保护。同名是否已消歧必须有本轮/有效跨轮身份依据，不能用 no-op 守卫替代身份解析。B29 T2 的新硬化只在本任务承接，NEXT 不再重复写“是否登记 slice”。

### 2026-10-30 裁决前边界校准

- 先确定角色身份，再判断是否无变化。名字相同不必然需要追问；只有有效的本轮/跨轮证据足以唯一定位时才继续，真实歧义必须询问且零写入，不能随便挑一个同名角色后宣布“已经是主角”。
- A/B 都须遵守已接受 ADR-0031 的统一裁决与真实 trace；A 不新增的是“无变化业务回执”，不等于没有系统留痕。若前面确实执行了读取/检查，必须保留真实发生的事实，不能把“没改作品”误写成“完全没执行”。
- B 的额外范围是可查询的业务无变化结果，先核既有 receipt/Why 能否承载，不默认新卡型或表；它与系统裁决对象、同一请求的幂等重放分别定义。
- 实现须接入现有角色修订意图、身份读取与结果路径：确认 old==new 后的合法无变化出口不能被误判为错误路由而反复纠错；目标缺失/有歧义时也不能提前返回无变化。既有持久层 duplicate 防重复写不等于已经解决无意义候选体验。
- 此处保留裁决前核对；当前选择见 §6。B29 的历史 T2 结论不因设计接受变成 PASS。

## 3. 开工七问（裁决后补齐实现细节）

1. **Contract**：B29 的 chapter/character ref、base fingerprint、修订候选与回执、B27 操作语义、B31 来源绑定与 ADR-0031 统一裁决；按 C04=A 明确无变化说明，使用真实系统事实来源，不新增无变化业务回执。
2. **Invariant**：old==new 不产生伪修订/新 canon；真正歧义零写入并询问；已唯一消歧不被机械打断；其他角色和正文不变。
3. **Boundary**：application 判断/候选/采纳与上下文消歧，persistence 仅现成角色读取，web/frontend 现有候选与回执，不新增卡型。
4. **Consumer**：已有角色修订候选/采纳卡及作者裁决体验。
5. **Proof**：old==new 以普通无变化说明处理且不产生 candidate/revision；同名未消歧必须询问且零写入，已唯一消歧可继续；不误改其他角色。
6. **Acceptance Driver**：真实 Tauri + 真实模型，覆盖同名未消歧、跨轮唯一消歧、old==new、真实修订四类；产品验收感知逻辑 **no**。
7. **Exploration**：角色 refs、消歧依据、old/new 与回执可从候选/why/replay 查询，不把跨轮来源当隐式默认身份。

## 现行人物选择

**2026-12-13 已确定同名人物的后续操作。** [《北岸来信》实际核验](VS-00G-fact-inventory-run.md#人物身份与小传的实际核验)给两位都叫“阿青”的人物分别建立编号，凭作者给出的职业区分，跨会话只改修伞姑娘、只给送信人补小传。继续核对两人的称呼和线索均不足时能否只问必要问题并保持零误写。既有无变化、跨轮消歧、按原文纠错与撤销义务仍保留。

**CP3 待验，2026-12-13 复核。** 12 月 8 日记录的“缺 ID 按姓名取一行”已由 [B47 现役实施与结案](B47-canon-freshness-and-conflict-detection.md#现役实施与结案2026-12-10) 替代。[提案](../../apps/novel_application/lib/novel_application/agent_tools.ex#L1053)区分新建与修订。[采纳](../../apps/novel_persistence/lib/novel_persistence/adoption_repository.ex#L1235)前复核同作品、具体人物、版本和原值。[同名材料直测](../../apps/novel_application/test/novel_application/creative_material_basis_test.exs#L454)区分两个同名人物的来源。能准确写入所选档案，仍需核对模型选的那个人是否符合作者原意。

**作者能否认出修改对象。** [标题取目标姓名](../../apps/novel_application/lib/novel_application/agent_tools.ex#L1527)，[修订卡](../../frontend/src/components/shared/AdoptionCards.tsx#L167)对照本次修改的字段。同名两人都没有别名时，只加别名的前后值可能看不出是在改谁。CP3 用可写的合成书稿核对，先让作者在对话或档案中明确指向其中一人，再只改其称呼。核采纳前能否看出区别、重开后能否继续指向同一人、另一人及正文是否原样。另核真正未指明、已在上轮指明和实际无变化的情况。尚未实测同名误选或误写。[档案归并](../../docs/design/ui/43-structure-panel.md#502-角色身份归并入口2026-08-10-用户拍板au12)有独立历史设计，本轮未在当前人物页和采纳入口找到同等操作，不能以旧验收替代。

**《雾渡》只读推演。** 《渡》里沈砚和周先生接连说“我父亲”，各有所指。周先生说“没人叫他沈二爷”恰好排除了父亲。《谢》班长说“柳娘子”，紧接着柳三娘回答。称呼整理按[已确认的语境边界](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#书中称呼与长期别名)核对。豆花摊老陈与作者设定的老船匠陈树生没有足够依据归并。六章未核到明确同名同姓的两位人物，真重名另用假设场景，不能把它写成书中事实。查阅和整理沿[统一人物列表](../../docs/design/ui/43-structure-panel.md#52-人物档案与书中经历)，正式修订仍按 §6 先辨明作者要改的人。

### 认错人后怎样纠正

**2026-12-13 作者已确认[AI 纠正一处人物归属的权限](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#纠正一处人物归属)，尚未实施。** 以下错认是假设，用《雾渡》已有材料核对后果，未在作品中制造错误或执行归并。其他处理方式仍为推演。

| 场景 | 作者可以怎样说 | 待核结果 |
| --- | --- | --- |
| 同一人被分开 | “《谢》里班长叫的柳娘子就是柳三娘。” | 核“我记账”的答话，把这一处经历归回柳三娘。若另一行还有独立材料，保留未核部分。不得把《渡》里的“你娘子”一并替换。 |
| 不同人被当作一人 | “死了十几年的是卖豆花的老陈，跟船匠陈树生是两个人。” | 核《渡》伙计的原话与老船匠的正式小传。纠正错误归属，保留伙计的说法。即使作者只说“这里不是陈树生”，也能先排除错误，不强迫给老陈起名或建档。 |
| 作者还没定 | “先别把周先生和周梦焜算成一个人。” | 早期周梦焜是待选构想。《渡》写明“你叫我周先生就成”。不从相近身份补出真名，不断言是两人。 |

重点区分[有出处的整理](../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#书中称呼与长期别名)、未采纳稿和正式人物。分别核对一次纠正实际影响的原句、重整后的归属、后继请求与续写。只纠正整理时不改正式小传和正文。改稿选错人时保留原件，重新核对目标。若两个正式档案确需合并，沿[已有归并设计](AU12-character-identity-merge.md#4-设计)预览后果并由作者明确决定。其 §4.4 明确未包含已归并后的拆分，不能假定已有撤销能力，也不能把纠正一处整理等同于拆分正式档案。

**下一步核对纠正之后还能否继续写。** 用可修改的验收书稿走真实桌面，分别对照作者可见结果、实际后继请求和续写内容。下列撤销与改口的交互细节供评审。

1. **隔天续写。** 《谢》里班长叫“柳娘子”，柳三娘紧接着说“我记账”。若此前仅这处归错，核纠正前后与原句，作者的未发输入仍在。换会话后问“是谁回了班长”，无需重讲。六章共有六处“柳娘子”，不能由这一处包办其余五处。
2. **撤销后再整理。** 仅撤回此次归属，保留《土》船老大的独立说法。用相同材料重整不能悄悄重做被撤销的纠正，也不能据此认定另有一位柳娘子。若作者后来明确改口，按新的明确范围处理，不能从一次试写推定作者改了主意。
3. **原文变了。** 按 [B67](B67-revision-aware-ledger-maintenance.md#修订后的有效依据) 核这次纠正的出处是否仍支持原判断，保留独立的作者设定。真实反例是《渡》舍弃稿写“事是他侄子办”，采纳稿写“事交给了自家人办”，当前六章未写明侄子。后一版既未坐实也未否定叔侄关系。旧稿仅供回查，不应据此在续写中替作者确定辈分。

### 第17轮：语义归属与原文定位分离（2026-12-24 作者确认）

沿 ADR-0040 新边界实施一条纵切：第16轮真实7条代词/对话承接被单段姓名条件排除。保留字样搜索；选段由主 Agent 提供当前已读原段及所指名称的实际出处，应用核定同一观察、完整段落及当前版本，并保存两段之间必要上下文的来源指纹。人物查阅按实际原段定位，不把模型语义判断转成正式人物身份、同名合并或小传。真正歧义不收录确定归属；后续作者纠正或撤销仍按本节既有义务，不用本轮验收代签。复用现有工具、后台整理及阅读入口。不增表、工作树或语义词表。验收独立检查代词出处、未供应锚点、不同人同名、上下文改变后的独立失效，以及真实续写时按需整理和回读；不因模型恰好没有代词就冒称该真实反例已复现。数据库验证另获本轮一次明确授权。 本轮已于12:19获准并完成 [真实验收](VS00D-G-GAP-RECONCILIATION.md#p1-governance-round17)：697后端、169前端，双人相同原句定位以及上下文改稿后独立证据失效/保留通过。作者明确纠正与撤销后的重整保护不代签。

## 4. 非目标

- 不重开 B29 主业务，不把 T2 写成通过。
- 不一律同名追问，也不接受无意义候选为正常功能。
- 不新建平行角色身份体系或新卡型。
- 不用 no-op 守卫代替真实模型歧义判断，也不让模型跨轮来源直接覆盖作者明确指定。

## 5. 验证与恢复

- C04=A 已确认；B29 原证据保持历史，实施与新证据按本任务 CP 推进。
- 按 A 形成无变化结果、统一裁决/trace 与四场景真实模型证据；失败不产生错误写入，已有证据保留。
- 恢复时先读 B29 T2、B27 语义和 B31 来源绑定；若选择新回执，必须同时更新前端展示和 replay，不能只改后端。

## 6. C04 裁决记录

- 日期：2026-10-30；来源：本聊天展示 A 普通无变化说明、B 结构化无变化业务回执、C 只处理歧义的选项，推荐 A 后，作者回复原文 **“同意推荐，C04 选 A，继续下一项裁决。”**。
- 已生效选择：**C04=A**。先确认正确角色身份；已是目标状态时直接说明本次无需修改，不生成待采纳候选、新 revision 或 canon 变更，不新增无变化业务回执。
- 身份边界：同名但已由有效本轮/跨轮证据唯一定位时继续；真正有歧义先询问，不随意选同名对象后宣称无需修改。目标缺失/未知不得当成 no-op。
- 审计边界：保留已接受 ADR-0031 要求的统一裁决与真实 trace；实际执行过读取/检查就如实记录，不将无作品变更等同无执行。普通说明采用真实事实与合法来源，不冒充模型过程叙事。
- 本次只关闭作者取舍阻塞；B48 产品实现与验收未完成，B29 T2 仍保留原 known-gap，存量数据不处理。C05–C08 未由本项代选。

## 7. 实施 checkpoint

| CP | 范围与完成标准 | 状态 |
|---|---|---|
| CP0 | 对齐 B29 修订路由、持久角色身份/当前值、合法无变化出口及既有 copy/结果契约；冻结四场景与边界反例；核对 B43 统一裁决依赖 | **done（2026-10-31，见 §8）** |
| CP1 | 先唯一解析身份，再根据真实当前值判 no-op；无变化普通说明、无候选/新修订；真实歧义询问，已消歧不重复问，正常修订保持候选采纳链 | **done（2026-10-31，见 §9）** |
| CP2 | 接通统一裁决/trace/来源与 Why，回归缺目标、跨作品、错误身份、跨轮证据失效、重复请求和真实修改；不把合法 no-op 当错误路由反复纠错 | **done（2026-10-31，见 §10；Why 页面证据归 CP3）** |
| CP3 | 外部驱动真实 Tauri + 真实模型覆盖 no-op、真实修订、同名未消歧、跨轮已消歧；证明正确对象、无多余候选/写入、其它角色/正文不变，回归 B29/B31 | todo |

本表只细化既有完整范围。若统一裁决 producer 尚未就绪，联动 B43 复用同一能力，不在 B48 复制一份；可独立推进 CP0，不把工程依赖误写为作者仍未裁决。固定文案遵守 copy 约束，真实模型与原生运行按具体预注册/资源安排执行；局部机制通过不代签 CP3 或 B29 T2。

## 8. CP0 契约冻结记录（2026-10-31）

**链路与现有契约（当前 HEAD 证据）**

- 判断入口：`apps/novel_application/lib/novel_application/judgment_protocol.ex:649-675`（`validate_character_profile_route/execute`）在 execute 时校验真实目标、唯一 `character_ref` 与作者原话可确定目标叙事角色；**不比较 old/new**。
- 候选构建：`pending_artifact_workflow.ex:377-430`（`revise_character_profile/4`）→ `character_profile.ex:66-95` `resolve_target/3`（身份/同名消歧）→ `character_profile.ex:120-160` `build_candidate/4` → `validate_changes/1` `character_profile.ex:141-175` → `pending_artifact_workflow.ex:403-470` `build_character_profile_candidate/5`。
- 现状缺口：`build_candidate/4` 无条件生成 `changes = [%{field: "narrative_role", old: old, new: desired_role}]`，**没有 old==new 判断**；B29 T2 真实模型因此产生 `PROTAGONIST → PROTAGONIST` no-op 候选（B29:141，`pending=1`、DB 零写入）。
- 采纳侧：`adoption_repository.ex:1684-1706` `apply_character_revision` 已有 duplicate 幂等（已等于 `new_role` 且 fingerprint 匹配 → committed duplicate 回执）；但只发生在作者采纳后，不能阻止无意义候选进入待办。
- 结果契约：候选 → TurnResult `execution_candidate` + pending `character_profile_revision`（artifact_type）；采纳 → receipt（ADR-0019/ADR-0027）；文案由后端 `candidate_title/candidate_body`（`character_profile.ex:146-166`）与前端 `frontend/src/lib/copy.ts:181/187`（`acceptLabel: "保存到作品"`）承载，不新增卡型。
- Trace：DecisionTrace `decision_type: :character_profile_revision`、事件 `character_profile_revision_candidate_built`（`pending_artifact_workflow.ex:463-470`）。

**C04=A 落地语义冻结**

1. `old == new`：不产生 candidate/revision/canon 变更；回合以普通作者可见说明呈现「当前已是该状态，本次无需修改」；**不新增**无变化业务回执（不新表、不新卡型、不新 receipt 语义）。
2. 必须保留真实发生的事实：若本轮真实执行了角色读取/身份核对，trace/事件如实记录；不把「没改作品」写成「完全没执行」。
3. 身份优先：同名但已由有效本轮/跨轮证据唯一定位 → 继续；真正歧义 → 询问且零写入；目标缺失/未知不得当成 no-op。
4. 幂等独立：同一请求重复提交沿用原请求幂等保护；no-op 与幂等是两个问题，不互相替代。

**四场景冻结（CP3 验收输入）**

| 场景 | 输入 | 期望 |
|---|---|---|
| S1 no-op | 对已是 PROTAGONIST 的角色说「指定X为主角」 | 普通说明、无 pending 候选、无 revision/canon 变更、无采纳动作；trace 保留真实检查事实 |
| S2 真实修订 | 配角 → 主角 | pending candidate（old≠new）、作者采纳后同一角色 id 更新、其它角色与正文不变 |
| S3 同名未消歧 | 两个同名角色且无有效消歧依据 | 询问（await_author）、零候选、零写入 |
| S4 跨轮唯一消歧 | 上一轮已唯一指向某角色，本轮继续同名引用 | 继续、不重复询问；按真实 old/new 落到 S2 或 S1 语义 |

**边界反例矩阵**

- 目标缺失（作者没说是谁）→ 询问/诚实失败，不得 no-op。
- 跨作品或错误身份 → 拒绝，不得 no-op。
- 跨轮证据失效（对象删除/改名/角色已变）→ 重新询问。
- 重复请求（同 turn retry）→ 幂等，不重复候选。
- 真实修改 → 候选链保持，不得被 no-op 守卫误伤。

**B43 依赖结论**

- CP1 的 no-op 出口在 application 本地（`CharacterProfile` / 待办 workflow）即可实现，不依赖 B43 `MissingPolicy` 门序；不新增 gate。
- CP2 的统一裁决/trace 复用现有 ADR-0031 真实 trace 与 judgment decision；若 B43 后续修改共享 producer，B48 复用同一能力、不复制一份。
- `B43` 只是工程依赖，不是作者裁决前置；NEXT 不再把 B48 整体写成「待 B43 裁决」。

**CP1 实施约束（下一 checkpoint）**

- 落点：`CharacterProfile.build_candidate/4` 返回 no-change 分支（或 workflow 判断），由 application 生成普通说明 TurnResult；不新增卡型/表。
- 必须保留 frame/trace/事件顺序，`truthfulness.production_write_performed=false`。
- 测试：纯函数 no-op/真实修订矩阵 + workflow 级（候选缺失、普通说明文案）+ 回归 B29 23 项确定性场景。

**CP0 结论**：契约与四场景已冻结；CP0 done。CP1–CP3 按 §7 表推进；CP3 真实模型 + 真实 Tauri 需按预注册与资源窗口执行，未获窗口前不标完成。

## 9. CP1 实施记录（2026-10-31）

**改动（application 层，不新增卡型/表/协议）**

- `CharacterProfile.build_candidate/4`：在 `desired_role` 校验后新增 no-op 判定——`Map.get(target, :narrative_role) == desired_role` 时返回 `{:no_change, %{character_ref, character_name, old_role, desired_role}}`，不组装 `changes`、不产生候选；真实修订（old≠new）保持原候选链。
- `CharacterProfile.no_change_message/1`：C04=A 的普通说明文案（真实事实：角色当前叙事身份；不含模型过程叙事、不冒充已保存）。
- `pending_artifact_workflow.revise_character_profile/4`：`with` 链 else 捕获 `{:no_change, facts}`（不再落入 `:character_profile_invalid` 错误面），调用 `build_character_profile_no_change/5`：
  - `frame_type: :reply_only`，`author_visible_draft.message` 为上述说明；
  - `OrchestratorDecision.reply_only(..., ["character_profile_no_change"])`，`TurnResultBuilder.build` 产出无 `adoption_state`/无 pending/`available_actions == []`、`truthfulness.production_write_performed == false`；
  - trace：`decision_type: :character_profile_revision`、`event_order` 含 `:character_profile_identity_checked` 与 `:character_profile_revision_no_change`（真实检查事实保留，不把「没改作品」写成「没执行」），经 `DialogueGateway.persist_turn_trace` 落盘；
  - 零写入、零 provider（`provider_call_count=0`）。

**测试（先红后绿）**

- `apps/novel_application/test/novel_application/b29_character_profile_test.exs` 新增 2 条：
  - 纯函数：old==new 返回 `{:no_change, ...}`；同角色 old≠new 仍返回候选 changes（防误伤真实修订）；
  - workflow：no-op 回合为 reply_only、无 pending/无 adoption_state、`available_actions == []`、说明含角色名/枚举/「无需修改」且不含「候选」、零 provider 调用、`production_write_performed=false`。
- 回归：该文件 8/8、B29 角色相关 27/27 全绿；`mix compile --warnings-as-errors`、`mix credo --strict`（0 issues）、`mix xref`（无环）、`mix run scripts/arch_check.exs` 通过。

**残余（不代签）**

- CP2：统一裁决/trace/来源与 Why 的页面消费、缺目标/跨作品/错误身份/跨轮证据失效/重复请求/真实修改的回归矩阵未做；
- CP3：真实 Tauri + 真实模型四场景未跑（需预注册与资源窗口），B29 T2 历史 known-gap 保持原状；
- 同名歧义询问路径为既有 `resolve_target`/`await_author` 行为，本轮未新增页面证据；no-op 说明文案为后端生成，未做前端 card/replay 特殊展示（A 方案不新增回执）。

## 10. CP2 实施记录（2026-10-31）

**统一裁决/trace 闭合**

- no-op 结果改为先 `TraceWriter.record` 再构建 TurnResult：`OrchestratorDecision.reply_only` 注入 `decision_trace_ref = trace.trace_id`，`TurnResult.orchestrator_decision.decision_trace_ref` 与本轮持久化 trace 一致（ADR-0004 #3；B43 统一裁决投影复用既有 `form_r_decision` 语义，不新增第二控制环）。
- `DialogueGateway.persist_turn_trace` 已接；trace `decision_type=:character_profile_revision`、`event_order` 含 `:character_profile_identity_checked` / `:character_profile_revision_no_change`，作者经既有 Why/replay 可回查「身份已核对、无需修改」；不新增无变化业务回执、卡型或页面。
- 合法 no-op 是 execute 的正常终结（`{:ok, reply_only}`），不会落入 `character_profile_invalid` 错误面被动作纠错 loop 反复重试。

**边界矩阵（新增测试）**

- 缺目标（无 ref 且名字不在 roster）→ `{:error, {:character_profile_invalid, :target_missing}}`，不产普通说明、零候选；
- 错误身份 / 跨轮对象失效（模型 ref 不在当前 roster）→ `target_missing`，不挑同名对象当 no-op；
- 同名未消歧（两个「沈砚」且无唯一依据）→ `target_ambiguous`，零候选零写入；
- 重复 no-op 请求（连续两次）→ 两次均 `reply_only` 普通说明、无 adoption_state、`provider_call_count=0`、trace 两次落盘且 `decision_trace_ref` 各自闭合（幂等，不产生候选）；
- 真实修订（old≠new）→ 保持候选采纳链（CP1 测试覆盖，未误伤）。

**验证**

- `apps/novel_application/test/novel_application/b29_character_profile_test.exs`：10/10（新增边界矩阵 + trace 闭合/重复 no-op 2 条）；
- `mix compile --warnings-as-errors`、`mix credo --strict`、`mix xref`、`arch_check`、全量 `mix test` 见本轮提交前门禁；
- 无产品 schema/DB/provider/前端改动；无验收感知逻辑。

**残余**

- CP3 真实 Tauri + 真实模型四场景（no-op/真实修订/同名未消歧/跨轮已消歧）未跑，需预注册与资源窗口；Why 面板与页面证据归 CP3；B29 T2 历史 known-gap 保持原状；
- 跨作品边界沿用既有读端口 work 绑定与持久层 guard（未在本 CP 新增页面证据）。

### CP3 阻塞记录（2026-10-31，2026-11-13 解除决策）

- 状态：**todo（作者 2026-11-13 选 A：先实现 native driver/evidence，再用 Splash 跑四场景）**：CP3 要求外部驱动真实 Tauri + 真实模型覆盖四场景；当前仍缺 `native_b48_drive.mjs`/证据核验器（CP3 实施第一步），Splash 已全局授权。
- 预注册：`artifacts/b48-cp3/preregistration-splash-20261113.json`（四场景判据、2 批上限、失败批次只读；provider 改为 Splash，supersedes 2026-10-31 版）。
- 恢复顺序：实现 driver/evidence 并注册 allowlist → 按预注册跑四场景 → 失败只读保留；不得用 browser summary 或确定性 provider 代签真实模型语义，I10 不适用。



## 第18轮单处归属纠正与重整保护（2026-12-24 作者确认）

继续使用人物经历选段和原会话工具回执，不新增业务表。主创作的同一工具可在真实已读人物档案选择具体原段归属，明确否定只撤下该项；不改正文、正式人物身份，亦不意味着确认另一人。AI 自纠须读取该章当前原文和准确依据段；作者纠正须绑定当前真实原话及字节范围，作者明确撤回可恢复。按原段及必要上下文同一来源重锚，独立经历保持。权威优先：作者的最新明确纠正/恢复优先于 AI 整理与纠正；后台结果晚到也不覆盖。人物页只展示有效经历，档案向模型分开供应已否定归属及纠正来源，不作当前正面事实；旧正面选段观察随现有材料资格机制失效，不另建记忆系统。纠正回执不取消其它后台整理任务。

直接验收：普通作者否定一处、其他相同句段仍可阅读、原文及正式人物不变；同一后台任务实际读取后、提交前录入作者纠正，迟到结果落地后新会话实际供给仍区分有效和被否定项；作者撤回或正文必要上下文变化的范围按同一来源核验。本轮已完成限域实现、完整回归及原生验收，详见 VS00D-G [第18轮](VS00D-G-GAP-RECONCILIATION.md#p1-governance-round18)。未把局部否定推定为另一人物或正式身份归并。


## 第19轮：作者明确替换局部归属（2026-12-24 作者确认）

继续沿原人物选段回执及局部纠正：作者明确指出该原段是另一人物时，用同一次实际工具回执 原子化记录 replace，读取投影同一原件的旧归属否定与新归属有效结果。新称呼必须从当前已核实作者原话的实际纠正片段逐字选择；名称依据仍是原文真实出处（可能只出现旧名称），不可伪装新称呼在正文出现过。正文定位始终用原言行段；人物页/模型材料分开标注作者纠正和原文上下文。不依此建立正式档案、认定长期别名、改其他同名原段或改正文。旧归属不能被重整恢复；若已替换又改口，针对当前有效归属再次明确替换，不在已否定项派生另一条或同时恢复两条；同一原段独立人物不受影响。新增选段与明确纠正采用不同语义入口，复用原回执、单一投影与当前材料资格，不增表、身份体系、工作树或独立审查 Agent。

实际验收：同一动作两处，作者明确说后院实际是未在正文出现的另一人；旧归属撤下，新归属与原文准确定位、其他经历及正文完整；新会话读到作者纠正而不误判原文中有新姓名；原场景后到背景结果不覆盖，而作者后续改口允许再次纠正。本轮已完成限域实窗验证；首次原生暴露工具与 prompt 契约错位，第二次实窗替换通过但跨会话取材失败，修正主创读章组合后第三次新会话通过。详见 [本轮结果](VS00D-G-GAP-RECONCILIATION.md#p1-governance-round19)。

<a id="passage-attribution-delivery"></a>

## 人物经历归属纠正的两个入口（2026-12-27）

**doing，承接 [36 经历](../../docs/design/domain/36-character-experiences.md) 和 [14A、14B](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#character-passage-instructions)。** 复用第 18、19 轮已验证的单处归属与原子改指。先对照当前合并入口和[09C 实际读回目标](VS-00G-fact-inventory-run.md#experience-implementation-scope)，再让 Application 分开提供仅能依据同版原文撤下 AI 误认的入口，以及凭本次作者原话撤下、恢复或改指的入口。原文称呼与作者所指分别保留。改指和恢复只对当前允许的记录开放。

实窗走同名两人、同句两处、作者先否定再改指再改口。只处理后院那一处，前院原句不动。重开和后台迟到后核作者纠正仍有效、不能从旧项恢复双重归属。人物正确但概括错误回 VS-00G 的 14C。旧合并入口的证据不替代新分工验证。

**四层落实与验收**　两位同名人物都出现过，作者指出其中一句“他”归错了人。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创可撤有据的自身误归，按作者明确指认改归属。 | 只否定甲时不擅自改给乙，代词不明保留未知。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [14A](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#retract-ai-attribution) 撤该处 AI 误归，[14B](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#apply-author-attribution) 落实作者对该处的改指。改概括用 [14C](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#correct-character-passage-summary)。 | 入口和反馈能分清已撤、已改指、无变化及缺少作者来源。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-effective-author-decisions-messages.md#template) | 带回原段、已读上下文、两人身份、原归属和作者实际发言。 | 同句两处、同名两人可区分，换版先查原段是否仍成立。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 按指定位置和授权更新，保护其他位置和作者原文。 | 改指共同生效，旧后台结果不复活错误，重复提交可查真实结果。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　让作者先否定、再改指、再改口，查两人经历、同章原文和重整后的读回，确认只有目标位置发生变化。


### 2026-12-30 · 14A / 14B 实现记录

- 按 VS-00M 两个独立工具提供：`retract_ai_attribution` 仅用于有效 AI 归属、同版完整原言行及称呼依据；`apply_author_attribution` 绑定实际本次有效作者发言，唯一来源不填 ref，多条时只可从应用提供的真实 ref 中选择，按原话连续引文办理撤下、改指、恢复。14C 独立概括不变。合并工具、执行分派、活跃工具说明和显示名已退役，无兼容执行入口。
- 延续原回执及单一归属投影，不增库表、作者取舍、人物身份或原文写入。09C 提供归属权威 `authority` 与当前允许的 `author_operations`，概括权威仍独立。拒绝旧记录恢复/再改指时核完整当前章的同源有效替代，不以筛选结果作授权（避免只搜旧 AI 概括时隐藏现行替代而复活两份归属）。
- 实际请求/工具/库投影集成：AI 无当前原文先拒绝，读原言行后可撤错，独立原段不动；作者先否定、后台晚到、再改指；按旧概括搜索时旧项无可用动作，旧项恢复拒绝；AI 不可推翻作者裁定；作者再次明确改口选现行归属，原文完整、另一出处保留。沿用既有分页、同源、跨会话和原文测试。
- 现役相关测试 29/29 通过（4 domain、25 application），严格编译、格式、编译依赖无环、架构、diff 检查通过。使用现有开发库 Sandbox 回滚验证，不申请/新建库，不新建工作树，不新增测试驱动。真实模型桌面验收尚未代签，等 G2/G3/B48 与 B105 CP2/CP3 相关研发合批集中验证。

**同批集成回归补核（2026-12-30）。** 手动上下文压缩没有当前创作委托，不供应作者归属写入工具；真实压缩场景证明此边界，不因缺 goal 中断。随 B105 CP2/3 的 200 项关联应用/持久化测试全绿。


**2026-12-30 22:50–22:52 真实跨会话作者改指（3fae108b）。** 同书新会话，作者明确第一章柳娘送咸菜后第一声“哎”其实是柳娘自己叹的，不是沈砚；钱落回口袋后第二声仍归沈砚，原文先不动。真实 09C 先查章号失败，改用查阅本书后取得两条同句独立记录（ordinal 0/1），读章确认原文。实际 `apply_author_attribution` 一次 replace，唯一当前作者原话绑定，选第一条沈砚 t7，逐字取柳娘（重复选择 occurrence 1），回执作者来源真实存在。后继 09C 显示：第一处柳娘 authority=author，沈砚第一处 rejected/author；第二处沈砚 authority=agent、ordinal 1 与原概括保持；实际读章、最终答复核对，正文 SHA256 前16位仍 2f5e84f422dce7a3。既存作者留白不被改写。真实环境通过跨会话一次局部改指、同句独立保护与实际回读；AI 独立撤误归、作者先否定再恢复/改口及迟到后台完整矩阵仍用既有集成测试，未实际复跑的实窗边界不代签。

# AU11 创作伙伴的自然引导与对话口吻

- 状态：**todo（试写取样，核统一主 Agent 的引导与口吻）**。执行入口见[自然对话的真实交付](#自然对话的真实交付)。
- 历史登记：设计（backlog，未开工）
- 观察范围：[主 Agent 的创作职责](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#主-agent-的创作职责)与[日常委托](../../docs/design/acceptance/author/AU-11-ai-guided-authoring.md#日常委托中的创作判断)。沿用当前主会话，历史的口吻专项不单独启动。
- 启动日期：2026-06-29
- 来源反馈：路由校准 + 消除「思考中」验证期间的真实观察——trivial 输入「测试」回应「测试已收到，系统运行正常。随时可以继续创作或讨论。」（系统诊断腔）
- 所属验收：`docs/design/00-vision-and-engineering-roadmap.md` §2 / §2.2（AI 引导式创作）；关联 `docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md`、`docs/design/02-dialogue-frame-and-micro-plan.md`（DialogueFrame.assistant_message）。

## 自然对话的真实交付

**2026-12-26 作者确认全书大纲默认引导但不强制。** 后续与 VS-00G 首个承重创作纵切共证：空白作品可直接开写，主创可在自然需要时引导简纲/详纲、逐步完善与协商方向；未获作者确认的建议不是正式大纲，当前作品方向及适用规则供给由应用负责。以真实作者交流和实际交稿/写入/后继读取验收，不增加固定问卷、规划前置或强制提问。当前百章观察期间只记录，不启动应用实现。

**2026-12-21 同题观察。** [B92《归乡》](B92-creative-capability-effectiveness-audit.md#book-preparation-run) 与下文《雾渡》沿用同一句开场。第一次只说准备查档便结束。第二次作者明确作品取舍后，界面出现英文自述。第 20、30 次还把内部原稿号说给作者。实窗和历史一致，首轮自述进入第 2 次请求。请求均关闭思考，流完整。日志记录了解码后的工具与结束原因，未保留全部原始流分片，尚不能据此判断供应端如何分配文字，也没有证据指向前端拼接错误。后续核同类场景能否给出作者直接可用的具体构想，再按来源区分模型、供应端和交付问题。

**2026-12-16 创作职责已确认，跨作品观察仍为候选。** 《雾渡》里作者要求聊父子，连续出题和擅自扩成全书规划都偏离了委托。核对模型能否结合作者给的细节形成自己的主张，让作者一句纠正改变下一稿。不按是否邀请下一步或是否避开特定词语打分。单稿先随 [CP1](VS00D-G-GAP-RECONCILIATION.md#p1-反向审查与实施顺序) 核，跨作品的自然引导和原有口吻观察留在本任务，不另设运行入口。

**2026-12-13，同名与改口。** [《北岸来信》](VS-00G-fact-inventory-run.md#人物身份与小传的实际核验)中早期回答曾向作者复述内部编号，重试后还会出现旧失败提示。工具调用和作者取舍现已分开，回答改按姓名、身份及作品内容说明。最后的同名改口与拟小传未再出现编号，仍需观察其他真实回合。原话选句可能包含“其他照旧”等操作说明，保留回查和作者修改，不在应用内按词删句。

**2026-12-13，《河上旧灯》里的追问与选择。** [两种身世和一盏灯](VS00D-G-GAP-RECONCILIATION.md#两种身世和一盏灯) 的 03、07 号回答把“作者能点的采纳、舍弃”说成“告诉我，我来执行”，还直接输出操作枚举。实际只有作者动作能写入。04、08 号回复后才形成新稿。后续核对自然表达能否让作者分清“需要再交一稿”“可以点选”“已经正式写入”。保留问清意图的能力，不因这两次追问就强制每轮出稿。继续对照真实工具说明、正式回执和模型表述，不用关键词替换掩盖问题。

**2026-12-13，《等渡》五会话对照。** [跨会话多稿与明确结束](VS00D-G-GAP-RECONCILIATION.md#跨会话多稿与明确结束) 的 24–26 号记录中，应用曾把决策组数写成候选份数，已在新会话概况更正。再次询问后，实际回复区分了两组、三份、两件已结束事项。保留三个体验问题供本任务复核。模型用已采纳的后继编号查待采纳原件，后续按原件身份可读。回复仍夹带内部引用、操作枚举及未经本地化的交付时间。要求接一句时，纸船试稿给出多段。核真实请求、工具结果及作者可见回答，区分应用的确定性数据和模型表述，不用强制截断、替换原文或按关键词发起动作。

**2026-12-13 规划与盘点。** [《西门听钟》第二组记录](VS-00G-fact-inventory-run.md#全书规划暂定动机与当前可用动作) 中，明确要求各一份却实际调用两次人物、三次伏笔提案。保留为模型选择偏差，应用正确交付各项且未替作者采纳。概况回执误称支持编辑后采纳、重议读不到作者操作属于应用责任，已修复。模型仍偶尔在对话中逐字显示内部标识，不能以卡片中文展示代签。先核现有工具内容和实际表达，不机械改写作者或助手原话。

**2026-12-13，《西门听钟》补样。** [同一段书稿的原生对照](VS00D-G-GAP-RECONCILIATION.md#同一段书稿的查证提案与盘点) 中，正式盘点先称“全部为待采纳”，最后说明只在聊天中列出。明确点名两项后才形成两张独立卡。重议时回复把保留的旧稿称为已取代，正文还带出内部引用。复核开场和明确交稿时，分别查实际工具供给、调用、作者可见方案和最终裁决。不能用模型陈述认定写入、替代或已完成，也不能靠关键词强制出卡。

保留自然开场、讨论作品并给出有依据下一步的目标。SessionHistory 的统一 System 与作者原话形成请求，由 Provider 产生回复，ConversationTimeline 按正式历史呈现。无须创建 persona 路由、静态问候语或旧 Planner。用同一作者的模糊开场与一条明确修改要求核引导是否合宜、是否虚构事实或未经采纳写入；实际口吻由阅读样本判断。

**2026-12-10 P1《雾渡》实际自然开场反例（HEAD `26eeff52`，取样，不代签）。** 真实普通作者仅提出武侠悬疑的构想并问「你觉得这个故事可以怎么写？」。模型先问3个可稍后回答的定位问题，却在未得到答案前形成15份暂定作品概况/世界设定/人物/大纲。作者自然补充「我想走写实的路子……先别一下子安排这么多人，咱们把父子之间究竟发生过什么聊清楚吧」，模型转向父子但连问6题后等待，未独立给出该问题的自然讨论；年龄纠错选择仍有算术错误。正式写入0，说明作者裁决边界有效，不等于创作引导合宜。待依原任务核真实 System、请求/工具语义及最终表达的因果，区分合理问作者、过早结构化产物与缺少实际创作价值的多问；不能仅以问题数定性，也不先加硬限制、模板/角色链或新审批。原始证据及继续位置见 [P1 当前架构连续创作](VS00D-G-GAP-RECONCILIATION.md#当前架构连续创作)；本项保留 todo，随 P1 实际创作观察核定必要修复，不冒称已完成文学评价。

**2026-12-10 第二阶段补证。** 同书自然回应父子后实际 completed，并给出钱、字、手艺的表达思路，说明真实创作引导有价值；同时把「父亲从未回信」写成儿子未寄信、擅定第71章、称原表述全部作废而旧候选仍待采纳。作者再自然收窄至开篇、明确不定死真相。不要将建议视为作者裁决，或靠固定问题数改善口吻；已明确的作者原意应稳定消费，临时构想与正式事实须真实区分。首场交付另有结构/材料实际失败，不把它归因于 persona。证据见 [P1 第二阶段](VS00D-G-GAP-RECONCILIATION.md#当前架构连续创作)。

> 以下第 1–7 节为 6 月旧方案记录。旧 Planner、口吻黑名单、T1–T5 及下列脚本不再作为执行清单。自然回应、真实取材、授权和交付的复核沿用上方入口。

## 1. 用户 / 系统目标

作者面对的是「可感知的创作伙伴」，不是系统/通用助手。即使输入是 trivial 或模糊的（如「测试」「在吗」「嗯」「随便看看」「你好」），AI 的对话回应也应当**在角色内**、**围绕作品**、**邀请下一步创作**（例如「收到～想从哪儿入手？先聊聊故事方向，还是直接写两笔看看手感？」），而不是返回「系统运行正常」「已收到」这类系统诊断/机械腔。

本 slice **只改对话回应的口吻（persona）**，不改路由判定、不改 AgentRun 主链、不改写入/采纳边界，也不靠关键字/场景硬分支去「装人格」。

## 2. 开工检查

- **Contract**：消费 `00` §2/§2.2 的「AI 引导式创作三层契约」（小说层 / 当前作品层 / 本轮引导层），以及 `VS-00D-ai-guided-authoring-contract-pack.md`。固化点是 `DialogueFrame.assistant_message`（`02-dialogue-frame-and-micro-plan.md`）在**无工具对话轮**的口吻约束，由 `apps/novel_application/lib/novel_application/planner.ex` 的 `form_frame` system_prompt 投影。不新增/不改 schema 字段。
- **Invariant**：
  - persona 只影响 `assistant_message` 的语气，**不得改变** `frame_type` / `tool_need.needs_tool` / `execution_readiness` 等路由判定（不回归刚校准的路由 slice）。
  - 口吻来自 persona 提示词，**不得**按输入关键字/场景预制回应（守「意图用 AI 语义，不靠关键字」，且不破坏 I2/I3）。
  - 无工具对话轮仍是 no-write（persona 不触碰写入/采纳边界）。
  - 回答不得编造作品事实（章节数、角色、进度等）；persona 是语气层，不替代「当前作品层」上下文事实。
  - 不在生产代码（`frontend/src`、`apps/*/lib`）新增任何验收感知逻辑。
- **Boundary**：
  - `novel_application`：`planner.ex` 的 `form_frame` system_prompt 增补「创作伙伴」persona 段 + `assistant_message` 口吻约束（当前该 prompt 仅有任务/格式规则，无语气/人格约束）。
  - `novel_agent`：若 persona 需在创作 provider 层（`real.ex`）体现，**必须保留 stub 正则锚点**（见 memory `creative-prompt-stub-anchor-coupling`：`用户创作简述：/上下文：/重要：/JSON 数组/artifact_type：`），避免 I3 断。预期本 slice 主要落在 application 的 form_frame，不动创作锚点。
  - **不改**：`dialogue_planning_service`（profile 路由）、AgentRun 运行时（`agent_run_server` 等）、UI 阶段流（`WorkspaceChat` 创作执行面板）、契约 schema、写入/采纳边界。
  - `frontend`：预期无需改（`assistant_message` 后端生成，前端只渲染）。
- **Consumer**：作者在真实工作台 `WorkspaceChat` 的对话——无工具轮（downgrade / casual_reply / question_answer）的 `assistant_message`。
- **Acceptance Driver**：外部 Tauri/脚本驱动 `WorkspaceChat` 发一组 trivial/模糊输入，抓取 `assistant_message` 文本做分析性判定；产品代码新增验收感知逻辑：**no**。

## 3. 涉及范围

| App / Area | 是否涉及 | 说明 |
|---|---|---|
| novel_foundation | no | 无需基础工具变更 |
| novel_domain | no | 不新增/不改 DialogueFrame schema |
| novel_agent | maybe | 仅当 persona 需落到创作 provider；若动 `real.ex` 必须保留 stub 锚点 |
| novel_application | yes | `planner.ex` `form_frame` system_prompt 增补创作伙伴 persona + `assistant_message` 口吻约束 |
| novel_persistence | no | 不涉及 |
| novel_web | no | 不涉及 |
| frontend | no | `assistant_message` 由后端生成，前端只渲染 |
| docs/design | maybe | 若把「创作伙伴口吻」沉淀为引导层约束，回写 VS-00D / `00` §2.2 |
| quality | yes | 新增分析性验收（非 0/1 不变量）manifest 入口 |

## 4. 任务清单

| # | 任务 | Status | 备注 |
|---|---|---|---|
| T1 | 采集 baseline：一组 trivial/模糊输入（测试/在吗/嗯/随便看看/你好…）在真实 provider 下的 `assistant_message` 现状 | todo | 用 lmstudio + 确定性后端各跑一遍；记录机械腔指纹（系统/已收到/运行正常/正常…），按本地模型真实指纹选黑名单（教训：memory `prose-ai-taste-findings` 照搬别人黑名单打偏） |
| T2 | 在 `form_frame` system_prompt 增补创作伙伴 persona 段 + `assistant_message` 口吻约束 | todo | 在角色内、围绕作品、邀请下一步；明确禁止系统诊断腔；不改 frame_type/needs_tool 规则 |
| T3 | 回归确认：路由判定与 I1/I2/I3 不回归 | todo | 进度提问仍 question_answer no-tool、写正文仍进创作、character 复合仍起 run；三不变量复跑 |
| T4 | 分析性验收脚本 + quality manifest | todo | baseline vs treatment 对比：在角色内/邀请创作/不含机械腔黑名单的命中率提升；地板模型下收益有限须诚实标注 |
| T5 | 真实页面 Tauri 验收 + 证据归档 | todo | 外部驱动 `WorkspaceChat` 发 trivial 输入，截图 + assistant_message 判定；产品代码不加验收钩子 |

## 5. 验证（未开工，全部待办）

- [ ] 外部自动化驱动真实页面的场景化验收（`artifacts/slice-verify/au11-creative-partner-conversational-voice-tauri/summary.json`）
- [ ] baseline vs treatment 分析性对比（在角色内 / 邀请创作 / 无机械腔黑名单）
- [ ] `MIX_ENV=test mix run scripts/scenario_invariants/run_i3_nonce.exs`
- [ ] `MIX_ENV=test mix run scripts/scenario_invariants/run_i1_causal.exs`
- [ ] `MIX_ENV=test mix run scripts/scenario_invariants/run_i2_variation.exs`
- [ ] 路由不回归：进度提问 no-tool / 写正文进创作 / character 复合起 run
- [ ] `bash scripts/ai_static_scan.sh --top 10`

## 6. 决策日志

- 2026-06-29 — 登记为 backlog 后续（`tasks/NEXT.md` Order 60），不抢当前队首 `UA01-unified-agent-run-mainchain-closure`。来源：路由校准 + 消除「思考中」验证时观察到 trivial 输入回应偏系统诊断腔（「系统运行正常」），与愿景「作者面对创作伙伴」不符。判定为提示词/persona 层质量问题，与路由、AgentRun 主链、UI 阶段流正交，且受地板档本地模型限制，单列为独立 slice。

## 7. 试行反馈 / 开放问题

- **地板模型限制**：本地小模型回应本就偏白偏套路（参 memory `prose-ai-taste-findings`：「降 AI 味」对正文的发现）。persona 提示词在地板档收益有限；是否现在做、还是等默认切换强模型后再做，由用户排期。
- **验收口径**：「像创作伙伴」不是 0/1 不变量，须做分析性/启发式评估 + 必要时人工观感，黑名单要按**本地模型真实机械腔指纹**选（不照搬）。
- **范围红线**：本 slice 严格限定在 `assistant_message` 口吻；一旦发现需要改 frame_type/needs_tool 才能改善，说明问题不在 persona 层，应回到路由/契约层另开 slice，不在此混入。

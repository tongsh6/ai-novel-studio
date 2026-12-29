# VS-00G · 人物档案与作者决定的实施和证据

[总任务](../VS-00G-fact-inventory-run.md) · [同组文档](README.md) · [当前排期](../../NEXT.md)

本页保留原阶段的判断、证据和未完事项。接手时按总任务和当前队列核对适用范围。

### 人物档案与作者决定的实施方案

**2026-12-26 作者批准后续排序。** 当前 P1 百章观察继续；收口后本任务首先承接 [VS-00C §5.2](../../../docs/design/contracts/VS-00C-creative-context-assembly-contract-pack.md#52-真实材料及其版本) 的稳定创作底座（当前作品方向/有效全书规则/已有大纲真实骨架）、跨会话和局部决定边界；沿 AU11、B42/B71、B92 等既有责任共享事实与作者可见结果。具体第一CP依 [任务依赖审查](../../2026-10-27-design-to-execution-reconciliation.md#246-作者裁决定稿) 先核实际实现与已通过范围，不重复快照、表、规划器或历史工具。排期获批不等于本轮改代码或建库授权。

**先证明作者不用再交代一遍。** 作者说“沈怀舟不是反派”，下一次另开对话只问“沈砚想起父亲当年替人记账。这个场景怎么写？”即使没有沈怀舟的小传，创作伙伴也能找到作者的决定，不按反派塑造父亲，也不替作者断定他一定是好人。作者可查到依据，旧稿仍可回看。要同时核对作者看到的结果和模型实际收到的材料。

产品边界见 [06 §4.5.5](../../../docs/design/06-memory-context-and-trace.md#455-对话中的作者决定)、[VS-00G](../../../docs/design/contracts/VS-00G-fact-completeness-and-provisioning-contract-pack.md#作品档案随创作按需整理) 和 [UI43 §5.2](../../../docs/design/ui/43-structure-panel.md#52-人物档案与书中经历)。下文是实施建议。具体存储、交付字段、工具形状和控件未冻结。以下步骤均包含作者入口、实际效果、后续消费和恢复，沿 [P1 采纳项复核](../VS00D-G-GAP-RECONCILIATION.md#采纳项重构复核) 分段取证。

#### 按作者能走完的场景推进

| 建议顺序 | 本步交付与依赖 | 作者如何判断这一步完成 |
| --- | --- | --- |
| 1. 换会话后接着写 | 从[实际缺口](character-sources.md#对话决定的跨会话使用)出发。先验证沈怀舟的例子，再把放弃旧构想、暂不定年龄放在同一句话里，检查三项能否分别处理。原话、提交结果、同书新会话按需使用、调整和撤销一起交付。无需先做人物编辑器 | [AU-09 新场景](../../../docs/design/acceptance/author/AU-09-story-memory.md#对话中的作者决定跨会话生效)通过。能从作品里找回决定并只改一项，重试不重复，试写不改决定，其他作品不受影响。旧反派候选可回看但不能当成当前选择 |
| 2. 没有小传也能查人 | [人物页](character-sources.md#从人物页查回书稿)共用正式档案、当前正文和第一步的决定。先做无需模型的按名查原文。续写或审读需要时由 AI 整理，作者也能主动补查。查原文可独立推进，整步须接通相关取舍 | 沈砚可查，陈树生可留在设定里，柳三娘只列一次。姓名命中、实际整理范围、作者设定和模型读法能分清。重开后有依据可查，采纳正文或打开档案不自动额外调用模型 |
| 3. 发现认错人就地纠正 | 基于第二步的原句和归属，按 [B48](../B48-character-revision-noop-and-ambiguity.md#认错人后怎样纠正) 核同人多称、真重名、误分和误合。AI 只能自行纠正有明确原文且无相反作者决定的一处整理。作者纠正或撤销时只影响选定范围 | 《谢》的柳娘子、《渡》的两位父亲和豆花摊老陈均能按语境辨认。撤销不波及其他出处，重新整理不会再次覆盖作者的选择。两份正式人物合并仍由作者明确决定，不能拿整理纠错替代正式拆分或归并 |
| 4. 一边修订一边继续写 | [B67](../B67-revision-aware-ledger-maintenance.md#修订后的有效依据) 核原文改动和独立出处，[B54](../B54-continuity-time-and-state/readback.md#75-雾渡三处试读) 核故事时点，[B64](../B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) 核局部适用性。正式修改复用 P1 与 [B101](../B101-author-direct-work-asset-editing.md#1-目标与边界) 核准的操作 | 无名白布可补查，谜底仍未定。《秤》试稿不改《谢》的去留。改一处旧文不能抹去另一章的独立依据。只改小传不代选身份稿，真实冲突可重议，原稿与作者手改仍可找回 |

各步当次就核对涉及的版本和撤销后果。例如第一步已经需要证明改口后旧决定不再生效，第四步才扩展到旧章、跨章与试稿联动。遇到当步必需的身份、来源或回执问题，立即沿相应责任任务处理。完成四步仍须按原范围核空规划综合盘点、明确要求的跨次暂用及否决、[长篇审读](../VS-00F-five-ledgers-three-state.md#长篇审读与裁决)和 [P1 连续创作](../VS00D-G-GAP-RECONCILIATION.md#当前架构连续创作)。不恢复旧盘点角色，不以试验通过替代完整验收。

#### 首步开工检查

**2026-12-13 技术设计检查点。** [ADR-0038 对话中的作品决定](../../../docs/design/adr/ADR-0038-work-author-decisions.md) 为 Accepted。首步复用已有作者动作及会话事务。下表为实施与验收依据。

| 项目 | 实施与复核依据 |
| --- | --- |
| Contract | [作者决定的读写方案](../../../docs/design/06-memory-context-and-trace.md#456-作者决定怎样进入现有创作链)、[VS-04 作者动作](../../../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#作者直接管理作品资产2026-12-11)、[07 工作台](../../../docs/design/07-workbench-ui-contract.md#25-统一主-agent-产品交互2026-12-02作者确认-u3)、[ADR-0035](../../../docs/design/adr/ADR-0035-session-scoped-canonical-authoring-context-v3.md)。先核实际作者消息如何指向原句、对象、范围和被替代项，再决定最小契约变更 |
| Invariant | [00c §7](../../../docs/design/00c-state-and-contract-atlas.md#7-全局不变量总账) 第 3、5、6、9–12、15 条。只有作者的明确取舍能直接生效。模型整理、试写、角色台词、舍弃一稿、打开历史都不新增作者授权。每项最多一次有效提交，可依据原话核对，撤销不影响同句其他项 |
| Boundary | `novel_domain` 负责一次决定的有效范围、替代与撤销规则。`novel_application` 负责主 Agent 理解后的来源核定、调用和后续取材。`novel_persistence` 保证提交、回执及当前读取一致。`novel_web` 交付工作台真实事实与动作。仅在跨应用契约确需变化时改 `novel_common`。不向 `novel_agent`、`novel_telemetry`、`novel_foundation`、桌面桥或供应商适配器下放人物和取舍判断 |
| Consumer | 当前工作台的作者输入、对话反馈和作品档案。下一位消费者是同书新会话的主 Agent。无小传也要能从档案找到本书取舍。作者和模型读取同一当前结果，旧会话保留当时事实 |
| Proof | 复用 [作者原文](../../../apps/novel_application/test/novel_application/author_content_tool_test.exs)、[材料来源](../../../apps/novel_application/test/novel_application/creative_material_basis_test.exs)、[会话准备](../../../apps/novel_application/test/novel_application/session_history_test.exs) 直接验证来源与请求。另核真实提交、逐项撤销、错作品、旧版本和重复请求，及作者能否在界面识别失败。不能用测试自造的错误认人当作已发生事故 |
| Acceptance Driver | 用 `bash scripts/dev.sh` 启动真实 Tauri，按本轮 PID 用外部系统辅助功能操作工作台。打开合成作品 → 发送自然话语 → 查看原话 → 同书另开 → 不复述取舍继续写 → 调整或撤销一项 → 断线恢复及重开 → 换书复核。留存关键界面和实际请求。不新增验收感知、专用接口或平行驱动。桌面受阻则未闭环 |
| Exploration | 依 [08 §8](../../../docs/design/08-novel-element-model.md#8-分期原则与落地归属)，新材料和可探索入口同批交付。按 [B42](../B42-model-behavior-evidence-tier.md#真实观察的取证链) 分开核对初始导航、模型主动查阅、实际观察进入下一次请求、候选引用与写作效果。再用“北坡”这一非人物创意验证复用，不给沈怀舟设置专用提示或固定取材流程 |

#### 首步接线与取舍

1. **理解与保存。** 从 [WorkspaceChannel](../../../apps/novel_web/lib/novel_web/channels/workspace_channel.ex#L121) 的实际输入进入。复用 [AuthoringAgent](../../../apps/novel_application/lib/novel_application/authoring_agent.ex#L847) 的真实交换与 [AuthoringSessionLog](../../../apps/novel_persistence/lib/novel_persistence/authoring_session_log.ex#L17) 的提交边界。先核模型只回复文字、开始创作、在作者补充或回答后继续时，哪些结果能携带明确决定及来源。不得给模型直接写正式作品的工具。应用未取得真实提交回执时，不能把模型复述显示成“已记住”。
2. **找回与改口。** 核 [WorkArchiveService](../../../apps/novel_application/lib/novel_application/work_archive_service.ex#L40) 如何让无小传的取舍可发现，沿 [CreativeMaterialBasis](../../../apps/novel_application/lib/novel_application/creative_material_basis.ex#L45) 与 [CreativeMaterialRepo](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L216) 核实际引用、有效版本和过时材料。调整、撤销走真实作者动作与提交回执，不伪装成候选采纳。历史原话和当前效力分开，不能因同一段历史仍可见而恢复旧方向。
3. **两处反馈。** [连接刷新](../../../frontend/src/hooks/useWorkspaceConnection.ts#L77) 当前在采纳通知时刷新作品数据。须核新增提交如何刷新对话、档案和重连恢复，避免只更新当前会话。沿现 Zod 契约和 Query 读取，决定的展示、原话与动作由同一业务组件在对话和档案消费。候选卡继续只处理真实候选。复用 UI 原语、文案和设计令牌，不按按钮文字、任意字段字符串或模型自然语言决定业务状态。
4. **旧稿再用。** 沈怀舟已有待定旧稿。先用实际入口核对作者改口后旧稿的查看、重议和可用动作。[现有正式范围](../../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex#L40)没有独立覆盖对话取舍。验证一次相关变更与一次无关变更，再决定如何复核受影响的旧方案。既不能让相关旧判断悄悄生效，也不能因一条取舍锁住全书候选。

#### 实施验收门禁

首步按实际覆盖记录。未核定的 AU-09 场景继续保留。

- [x] 复核开工七问和真实输入，按 [AGENTS](../../../AGENTS.md)、[编码规范](../../../docs/coding-standards/index.md) 和 [工程门禁](../../../docs/engineering/quality-gates.md) 逐项执行。沿用历史端到端取证经验，不搬回旧路由、固定材料包、自动章摘要或独立记忆管理页。
- [x] 后端执行 `mix compile --warnings-as-errors`、`mix format --check-formatted`、`mix xref graph --format cycles --label compile-connected --fail-above 0`、`mix run --no-start scripts/arch_check.exs`、`git diff --check`。按实际测试路径先核复用和回滚条件。全量 `MIX_ENV=test mix test` 按项目要求使用当次明确批准的临时库，经 `NOVEL_DB_PATH` 传入，用完回收。未执行不得签收。
- [x] 前端在 `frontend` 执行 `pnpm typecheck`、`pnpm lint`、`pnpm test -- --run`、`pnpm build`，按桌面规则核 Tauri 构建。界面、文案、组件与交互同批核验，交付真实应用截图。
- [ ] 真实窗口配合本机 Splash，分列真实模型选择、应用供给、实际提交与作者体验。对照后继请求、作品当前结果和重开结果，保留失败与未覆盖项。仅用授权的可修改样本完成写入，保护《雾渡》原件。按实际归属释放本轮资源。

#### 取舍与概览的桌面核对

2026-12-13，基线 `3984f2ce`。原生窗口经 `bash scripts/dev.sh` 配合外部 macOS 辅助功能操作，按进程及窗口号核合成作品。下文图号和日志在 `artifacts/work-decisions-20261213-01a26b24/`，请求行号指 `llm/2026-12-13.jsonl`。提交记录与真实请求的内容、来源、覆盖、版本、状态逐次核对结果见 `verified-facts.json`。临时验收状态已回收，不依赖保留作品副本。

| 场景 | 实际结果及证据 |
| --- | --- |
| 讨论时说定三件事 | 本机 Splash 第 1 次请求选择三段真实作者输入。第 2 次收到实际交付。与识别同批的旧读取已失效。新会话第 4 次主动查本书取舍，第 5 次收到三项。没有建人物或多出三份候选。模型一度把“不按反派写”扩大为正面角色，语义判据未通过 |
| 手改和重查 | 请求 8–10 查人物与正文后仍答年龄未定，见 08 图。将变更说明和可重查路径归到通用材料来源。第 11、13 次请求均未预填新年龄，模型主动重查决定，第 12、14 次收到四十七和四十九。试写没有变更作品。见 09–11 图 |
| 过程与决策 | 图 13–20。概览不放取舍数量或入口。无小传时可按原话查人。单项调整至五十，历史显示后来已调整。撤销后原回执仍在，已定项只剩其余两项。新会话请求 15、16 重查得到两项。模型答复中出现内部标识，沿 [AU11](../AU11-creative-partner-conversational-voice.md#自然对话的真实交付) 核其自然表达 |
| 读过与真正选用 | 第 17 次已收到取舍，但提案未声明任何采用依据，应用显示未绑定。补正共享取材契约对可选作品资料的描述。新会话明确要求说明依据，第 19 次查决定和待选，第 20 次定点查旧稿，第 21 次另拟小传且只选“沈怀舟不是反派”。查看实际依据可回查。见图 21–23。问法与任务不同，不能推断模型以后一定会申报 |
| 改口后看旧稿 | 作者改为立场留白。初验点击采纳才被拒，见图 24。改由服务端在展示动作前批量核对真实选用的取舍版本。重开后对应候选保留原文、原依据，提示变化并可重议，见图 28。单项隔离和旧窗口重放另有直接产品测试。没有根据同名自动改动未关联稿 |
| 作品资料 | 请求 23、24 交付一份作品概况候选。书名以外十项在采纳前均未进入概览，采纳后显示，重启仍在。目标 12 万字未增加任何已采纳正文。图 25、26、29。基本信息的后续评审见 [B101](../B101-author-direct-work-asset-editing.md) |

**工程复核。** 后端零警告编译、格式、编译依赖无环、架构检查及 527 项测试通过。前端类型、lint、149 项测试、前端构建通过。复用现有依赖重建后端 sidecar 和 Tauri，产出本地应用与 DMG，未安装或发布。Vite 仍提示包体大小和动态导入。新取舍对象文件变异测试 29 个变异均被识别。四个取舍组件与逻辑文件未发现重复，圈复杂度最高 9，未采集覆盖率，不能据此报告 CRAP 分数。

**资源。** 既有开发库只写本轮合成作品。退出后按精确身份清理，提交前后核对 38 个表的原始行指纹、外键和完整性，恢复至本轮开始状态，见 `cleanup.json`。经逐次批准的唯一测试库 `/private/tmp/ai-novel-work-decisions-01a26b24/decisions.db` 及附属、独立配置和本轮开发服务均已回收。本机 Splash 保持原状。《雾渡》仅作只读核对。

**尚未闭环。** 继续验证同名换书、仅限一章、混合引用或对白、等待或断线中途恢复、旧稿交付后新增影响及未申报依据的场景。不能把桌面重开当成中途断线验证，或把命中名字当作已绑定人物。涉及已有资料的取舍是否准确用于新文、同名异人如何纠正与人物经历按需整理仍按后续场景推进。

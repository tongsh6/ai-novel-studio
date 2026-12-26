# NEXT

> 只维护当前选择、候选顺序与启动条件。任务状态读原任务。全量历史去向见[全任务池复核 §19](2026-10-27-design-to-execution-reconciliation.md#19-全任务池的产品必要性与架构适配)，排期与原任务衔接见[统一创作决策 §23](2026-10-27-design-to-execution-reconciliation.md#23-统一创作决策的排期衔接)。

## 当前任务

| 任务 | 下一步 | 状态来源 |
|---|---|---|
| P1 · 真实长篇连续创作 | 继续当前开发库《天龙八部神游记》真实普通作者交互，逐章审读、分析、记录，50/100章阶段汇总；100章正式回读后收尾并按原判据评估 P1 实际闭环缺口。仅观察，不因本次排序启动研发修改；不建临时库。 | [连续创作（doing）](slices/VS00D-G-GAP-RECONCILIATION.md#当前架构连续创作) · [本次作者裁决与起点](slices/VS00D-G-GAP-RECONCILIATION.md#p1-tianlong-long-continuity-20261224) |

## 后续候选

普通研发缺陷按原 owner 与优先级登记和处理；现役主线不再重开已结束的 Clean。

2026-12-26 作者确认[产品阶段与任务依赖的暂定排序](2026-10-27-design-to-execution-reconciliation.md#246-作者裁决定稿)；50章阶段复盘、100章观察完成后按实际问题、证据及依赖重新审查并重排，不将现顺序锁死。当前百章观察完成后，按现役完整作者闭环（P1）→稳定中长篇（P2）→成熟长篇（P3/P4）逐步验收。顺位是下一步的建议优先序，不是30项任务全部串行完工的门槛；各阶段均穿插安全、实际运行、读回与恢复的证据，独立扩展不阻塞核心。先处理已证实的作品损害、越权及实际阻断，按原任务剩余CP和依赖前移；受阻时保持其真实条件，不因排期变更授权实现或资源。

| 顺位 | 任务 | 下一步与排在这里的原因 |
|---|---|---|
| 1 | [VS-00G · 人物档案与作者决定](slices/VS-00G-fact-inventory-run.md#从书稿整理设定) | 百章观察收口后的首个承重纵切：核作品方向、当前适用全书规则及已确认大纲主动供给，局部决定与长期方向分责；随 AU11/B42/B71 共证真实请求、版本、跨会话和续写。身份纠错与其他原义务保留。 |
| 2 | [AU11 · 创作伙伴的自然引导](slices/AU11-creative-partner-conversational-voice.md#自然对话的真实交付) | 与 VS-00G 同一真实作者旅程核自然引导、简纲/详纲可选及无纲直接开写、改口与明确作者决定；不强制提问或规划步骤。保留实际交稿/答复与原有自然交互验证。 |
| 3 | [B42 · 模型是否真的查证](slices/B42-model-behavior-evidence-tier.md#真实观察的取证链) | 与各纵切共同核实际底座、读取、后继物理请求、模型使用和文学效果；以31/32章证据区分应用缺口与模型语义偏差，不另起模型横评或先完成整批。 |
| 4 | [B71 · 工具正文流与最终范围](slices/B71-provider-message-fidelity.md#现行模型链与流式证据) | 与 B42、VS-00G/AU11 共证实际 RequestIR 内容、来源/版本、工具正文流及终答；R19 同源接管补证不重复，原协议独立义务保留。 |
| 5 | [B82 · 真实模型交换证据](slices/B82-b71-golden-slice-evidence.md#三种协议的实际验证) | 本地 G3/G5：复用 P1 实际拒绝/纠正/作者裁决及后继请求，核传输与实际效果。官方云端凭证另列；不等待三协议全部结案才改善本地创作。 |
| 6 | [B57 · 作品材料与写入权限](slices/B57-sec-injection-boundary.md) | 跨阶段硬底线：先核当前权限、来源及真实可达反例；实际越权或损害立即前移。需受控库另获授权，不恢复旧 harness。 |
| 7 | [B64 · 指定章节的事实窗口](slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) | 指定旧章实际取材时核规则/事实适用窗；复用当前目标保护和来源版本，不将长期规则机械套给旧章或预建时点模型。 |
| 8 | [B67 · 旧章修订后有效依据](slices/B67-revision-aware-ledger-maintenance.md#修订后的有效依据) | 已有正式原文/独立来源真实范围通过，优先核本书回改、下游事实过期和不相关决定保留；有真实冲突或迟到结果再补，不恢复旧摘要/账本。 |
| 9 | [B54 · 故事时间与时点状态](slices/B54-continuity-time-and-state.md#75-雾渡三处试读) | 以 P1 航程、孩子接回与旧船期等实际证据核时间/位置/已发生事实；若原文已实供却被模型误用不默认新增时点机制。原CP1a实模未全闭环保留。 |
| 10 | [B48 · 修订正确的人物](slices/B48-character-revision-noop-and-ambiguity.md#现行人物选择) | 同名、归属纠正、撤销和重整限定真实人物身份；已有部分实窗通过，剩余歧义与错误写入有实际场景才核，不重做 B47。 |
| 11 | [B101 · 档案作者操作与创作协作闭环](slices/B101-author-direct-work-asset-editing.md) | 按真实作者校稿/明确设定直接修订需求核当前能力，已有概览分区/重开不重做；与 B67/B48 同源验证，文学判断仍由主创协作。  [已验证概览范围](slices/B101-author-direct-work-asset-editing.md#分区保存与重开) |
| 12 | [AU08 · 阅读失败与恢复](slices/AU08-file-level-closure.md#阅读失败与重读) | P1整书作品闭环可先用现书验证；真实空态、读取失败、重开/重连回同一书和章，复用同一正式阅读源。 |
| 13 | [P1 · 成稿数量与缺章](slices/P1-word-count-audit.md#现行阅读审计) | 现役书稿可同次核实际目录、空正文、计量和导出同源；不恢复硬字数/缺纲硬门或把合法跳写判损。 |
| 14 | [AU10 · 导出完整性与失败](slices/AU10-workbench-recovery-taskstate.md#导出完整性与失败) | 现役导出已复用同次正式快照与 staging 写入，优先核真实多章文件完整、失败、取消与重试；不因旧缺口描述重做系统。 |
| 15 | [AU03 · 从只读历史另开对话](slices/AU03-branch-from-history.md#从历史来源另开) | 普通新会话和合法历史回查随 P1 核；明确从历史某回合另开的独立操作按实际需求验证，不是普通恢复的前置。 |
| 16 | [B66 · 工作区备份与恢复](slices/B66-local-workspace-backup-restore.md#快照的当前桌面边界) | 核工作区备份/恢复设计、独立于 Markdown 导出的实际完整性；高风险恢复/对外真实使用前取证，具体库另授权，不阻塞普通非破坏性编辑。 |
| 17 | [VS-00F · 长篇审读与作者裁决](slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决) | 从50/100章观察形成阶段主线、人物、伏笔/身份和世界观审读；计划与实际正文、作者决定分离，可选择保留偏离。P2质量验收前完善实际缺口，不恢复五账。 |
| 18 | [B85 · 模型窗口设置](slices/B85-model-context-window-settings.md#设置值与实际运行值) | 当前目标模型窗口保存与实际运行值同步核；与 SU01 共享配置真实状态，不用调整窗口替代 B95 合法上下文治理。 |
| 19 | [SU04 · 现役启动失败反馈](slices/SU04-desktop-sidecar-packaging.md#现役启动失败反馈) | 每阶段目标平台启动/失败/恢复及资源归属独立核查；固定端口可以先验。打包、其他平台、签名继续依授权及 CI 正式 Tag。 |
| 20 | [B88 · 桌面服务端口](slices/B88-configurable-sidecar-port.md#端口与打包消费者) | 仅在目标环境端口配置/冲突有实际需求时核端口、HTTP/WS、loopback同源；与 SU04 共享必要真实证据，非固定端口验收总前置。 |
| 21 | [B83 · 供应商用量回报](slices/B83-vendor-stream-options-matrix.md#供应商用量的核对) | 用量实际返回/缺失、结束状态与供应商分别核证；作为长篇运行与预算证据，不以用量高提前启动 Token 优化。 |
| 22 | [B90 · 只改排版](slices/B90-application-formatting-capability.md#排版的当前材料与事务) | 独立排版产品价值；出现真实只改分段场景核前后非换行字节和真实阅读/采纳，不阻塞长篇文学闭环。 |
| 23 | [B89 · 作者有界委托](slices/B89-author-controlled-execution.md#作者委托的最小闭环) | 有界委托真实目标、效果、期限/预算及撤销；只在需要自动正式写入时成为硬前置，普通自然作者协作不等整批。 |
| 24 | [B52 · 批量初稿](slices/B52-longrun-batch-draft.md#逐章交稿与恢复) | 纯逐章初稿两至三章、取消/恢复及正确已交稿；可独立于 B89 全部功能。长期批量与恢复仍属 P4 原承诺，不作为 P1/P2 的硬前置。 |
| 25 | [B50 · 按需独立复核](slices/B50-multi-agent-current-boundary.md#按需的独立复核) | 在真实审读样本比较独立视角净新增发现/误报/时延预算；无增量就不推广，不建多 Agent 平台，不作为批稿前置。 |
| 26 | [B99 · 人物与势力关系](slices/B99-character-and-faction-views.md) | CP0设计，人物事实/身份/作者纠正已有真实来源后核关系与势力展示的实际书稿价值；不是先写三章的前置。 |
| 27 | [B98 · 本书资料库](slices/B98-work-reference-library.md) | CP0设计，本书实际参考资料、出处与作品事实来源隔离；优先真实消费者及安全边界。 |
| 28 | [B97 · 作者个人素材](slices/B97-author-creative-assets.md) | 仅CP0设计，作者原件、跨作品明确授权及实际消费；不与单书资料库重复。 |
| 29 | [B100 · 多模态创作能力设计](slices/B100-multimodal-authoring.md) | 仅CP0设计，封面首个真实多模态场景；未批准实施，不抢文本创作主线。 |
| 30 | [SU03 · 助手昵称必要性复核](slices/SU03-file-level-closure.md#助手昵称的现役产品必要性) | 核作品级昵称真实偏好及独立作者价值，保留或完整退役待裁决；不是发布或文学能力门槛。 |

## 阻塞与条件项

- [B92 · 章级创作用例与 Application API 收敛](slices/B92-creative-capability-effectiveness-audit.md#chapter-use-case-convergence)：剩余范围依实际作者创作反馈核定；已完成纵切不再重复验收，显式结构合并按真实需求触发。
- [S5《雾渡》第七章](slices/VS00D-G-GAP-RECONCILIATION.md#s5-第七章再修与取材回查)的四稿等作者选择后再处理相应写入与续章；不阻塞当前 P1《天龙八部神游记》连续创作。合成书稿的统一问答、暂缓重提及沈砚旧稿核查可依原任务独立推进。其余协议实测、重开阅读和启动器停止后遗留进程问题见[原任务](slices/VS00D-G-GAP-RECONCILIATION.md#领域对象与模型请求结构保真治理2026-12-11doing)。
- [B102 通用能力消费实验](slices/B102-application-capability-consumption.md)暂停。其他领域也出现可复现的共性应用缺口时再评估。
- [B95 长历史合法退出与有界工作上下文](slices/B95-long-history-bounded-supply.md#当前阶段核查与启动条件2026-12-11)：作者明确独立 Token/规模优化延期至持续稳定产出合格小说；已有容量、安全、整理和合法回查边界保留。若实际供给破坏作品正确性、作者意图或持续创作，则按原 owner 核处理。
- [B103 超长篇容量与派生数据治理](slices/B103-long-work-scale-and-storage.md)：Clean 已结束；50/100章复用现书与日志只读核规模、查询、呈现和保留数据趋势，作为当前观察的一部分。P2 扩大前按原任务设计范围核容量专项的真实必要性与资源授权；不建库、不提前实施、不代签真实文学能力。
- [B104 主创 Agent 动态执行计划与进度反馈](slices/B104-agent-dynamic-plan-feedback.md)：按复杂任务的真实进度反馈需求核设计优先级，Clean 已结束但独立设计/实施尚未启动；不等于全书大纲，也不是普通写章或 P2 的固定前置，不恢复旧 Planner。
- [R19 公开叙事流与正式消息接管专项](slices/B87-model-interaction-request-projection/R19.md#2026-12-09-既有能力回归同源流式接管专项修复尚未闭环)：已有机制修复，原生与实际事务补证需具体资源授权；与 B71/B82 共享符合范围的真实证据，不重开 B87 整批。
- [SU01 模型配置保存与恢复](slices/SU01-file-level-closure.md#剩余验收阻塞2026-12-10)：非法端点及合成 key 原生验收待空闲 Mac 与合法输入/人工辅助，不阻塞无 key 本机模型路径。B85 仅负责窗口设置独有义务。
- [B55 风格与偏好](slices/B55-style-objects-and-consumption.md)、[B56 质量提醒](slices/B56-quality-maintenance-gates.md)按 VS-00F/B67/P1 真实场景核各自独立机制。B56 CP3 仍待 B54 的实际时间与时点状态能力。
- [B27 模型语义](slices/B27-systematic-prompt-and-intent-integration.md#2026-12-04-r08-限域结案后的模型语义残余承接)：保留 M02/M18 失败和独立复验条件；不把模型选型或理解力评估作当前专项。Q3C 已按现役原文登记范围结案；新的实际作者来源缺陷回相应 owner。[I10 文学盲评](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排)待适格样本与作者指定评审。
- [B82](slices/B82-b71-golden-slice-evidence.md) 的官方 Responses/Anthropic 实模、[B83](slices/B83-vendor-stream-options-matrix.md) 官方用量选项待对应凭证/授权；本地可执行小节已列候选。
- [B79 书稿迁入](slices/B79-work-import-and-analysis.md)待作者确认启动；[B84 平台和工程余项](slices/B84-web-slow-tests-and-arch-debt.md)依原作者恢复条件；[B65 打包版来源](slices/B65-local-http-websocket-origin-boundary.md)与 [SU04 跨平台/签名余项](slices/SU04-desktop-sidecar-packaging.md#未闭环--后续)依各自设备、证书、外部取证条件，本机可独立部分见候选。
- [B78 职责债务](slices/B78-module-size-debt.md)随具体业务冲突触发，[B72 语料](slices/B72-author-behavior-offline-corpus-expansion.md)待现役消费者，[B53 后续长篇里程碑](slices/B53-p2-500k-milestone.md)、[B68 经验规则](slices/B68-experience-rule-governance.md)、[B77 常驻目标研究](slices/B77-goal-centric-runtime-architecture.md)保留原延期条件；其中 B53 在现役 P1 完整创作闭环与容量/恢复关键风险核定后，经作者预算/排期确认进入 P2 实证。P3/P4 原规模承诺保持。
- 原队列其它未排期、已转交和条件项按[全量去向](2026-10-27-design-to-execution-reconciliation.md#没有单独文件的工作项)及[§19 逐项处置](2026-10-27-design-to-execution-reconciliation.md#19-全任务池的产品必要性与架构适配)回查，不因未进入候选而销账。任何新库、工作树、真实作者内容及外部资源仍须原具体授权。

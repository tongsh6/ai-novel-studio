# NEXT

> 只维护当前选择、候选顺序与启动条件。任务状态读原任务。全量历史去向见[全任务池复核 §19](2026-10-27-design-to-execution-reconciliation.md#19-全任务池的产品必要性与架构适配)，排期与原任务衔接见[统一创作决策 §23](2026-10-27-design-to-execution-reconciliation.md#23-统一创作决策的排期衔接)。

## 当前任务

| 任务 | 下一步 | 状态来源 |
|---|---|---|
| P1 · 统一创作决策交互与生命周期重构 | CP3 六类材料，[同一句话的讨论与按原话登记](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp3-verbatim)、[同句明确授权直接写入](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp3-verbatim-direct)、[已有结果、部分相同、同名人物、人物转述](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp3-attribution)与[人物谎言与推断](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp3-lie-inference)已实窗核对；CP4 已核[新会话回查既有规则与人物](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp4-cross-session)，[整卷三轮修改与改回初稿](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp4-volume-rounds-pass)已按点击「继续讨论」路径通过，[跨会话两条独立分支的回查与单独采纳](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp4-branches)与[主输入文字「继续讨论」路径复核](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp4-main-input-continue)已核（后者未复现旧题残留），[旧 author_input 不能授权新会话采纳](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp4-old-author-input)已以直接测试核实；CP5 已[从空书连续写到三章并阅读](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-continuity-02)（前两章[曾重开读过](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-continuity-01)）。[BUG-012](slices/VS00D-G-GAP-RECONCILIATION.md#bug-012) 已复验，见[交付与确认题清理及最新快照核对](slices/VS00D-G-GAP-RECONCILIATION.md#p1-delivery-outcome-cleanup)。从 [CP5 整书大纲与跨会话取材](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-outline-direction)接续，已验证[逐项确认与连续采纳](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-individual-confirmation)，沿[《归乡》自然多轮对照](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-guixiang-natural)与[跨章正式改稿对照](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-cross-chapter-facts)，已核[自然反馈纠正章位、新会话取用最新正式事实](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-correction-fresh-session)，[十章级连续正式采纳实窗](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-ten-chapter)原核至七章；[BUG-021](slices/VS00D-G-GAP-RECONCILIATION.md#bug-021)已修及真实桌面复验，[十章续验](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-ten-chapter-bug021)按正式七章、九章正文重锚，最终一卷十章逐段回读全部一致，错误追加未生效；[跨会话续至十二章及历史显示](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-session-history)已核两个空新会话、旧11及32条记录、原稿/采纳/只读和分页、跨章实际取材；[CP5 B67 独立来源与 C2F 采纳后停止专项](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-b67-c2f)已核：真实旧章修订后现役来源失效、独立来源与作者裁决保留、第三章交付和旧原文回查；C2F 实际采纳后 no_progress 的直接集成回归及真实桌面主动停止反馈通过，不冒称再现原实模 no_progress。[CP5 退出判据对账](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-closure-audit)与[同书冷启动、后继与导出合验](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-cold-restart-export)已核：复用十二章真实正文，完全退出/重开同会话记录和原生显示一致，实际自然续第十三章、正式采纳、13章Markdown逐字导出通过，前12章未变，唯一临时库已回收。CP5 当前应用工程范围收口；原从大纲无重锚长跑限制、真实作者选稿、独立文学评判保留，不重复写章。按作者指定 CP1→CP2→CP3→CP4 顺序，[CP1 剩余义务复核](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp1-remaining-audit)已核主链既有证据与当前实现，[正式采纳后回执丢失/完全冷启动](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp1-cold-receipt)真实 Mac 通过：独立写入1次、原投递冷启动只查回执、正式稿及23条历史不变、Outbox核销；CP1 当前工程范围收口，BUG-001/006 保留非阻塞跟踪。[CP2 依赖资格实证](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp2-dependency-audit)已核无关变化可采用、实际依赖失效拒绝，真实档案仍存在只读候选卡。作者要求取消候选卡；[BUG-022 旧待采纳交互残留](slices/VS00D-G-GAP-RECONCILIATION.md#bug-022)已由《神仙》实际请求和当前源码核实。[Prompt/工具/应用事务/界面纵向审查](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp2-vertical-author-decision-audit)已完成；发现后端仍有部分独立写入口。作者已确认[统一交付与问答契约定稿](../docs/design/contracts/VS-04-adoption-boundary-contract-pack.md#p1-unified-delivery-20261223)，[分组实施边界](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-implementation)确定；[组1a 人物/正文统一确认首个纵切](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-01a)限域实现和验证：真实单人随稿确认、多人自然补充后逐项裁决、227项后端回归；实际多人备齐后首题仍未实窗签收，已修等待时工具供应矛盾。[组1b 第一纵切](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-01b)统一六类交付入口、已交稿各自确认/互斥选稿并退役模型手拼效果；真实跨会话人物/设定即时生效、稍后决定后同名概况两稿逐一阅读及选择原稿2通过（192后端、181前端），唯一隔离资源已回收。[组1b 文字手改纵切](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-text-edit)统一正文、世界规则及人物摘要修订的准确来源与编辑裁决；195后端+6 Channel、181前端通过，真实原生编辑区、实际content_edit及未改原稿的正确回执通过，改字后的实际写入由集成回归证明。[组1b 人物及概况字段手改](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-profile-edit)同一原稿身份及字段提交，真实桌面2→3卷和配角→主角后正式写入且其他字段未改，202后端/Channel、181前端通过，唯一隔离资源回收。[组1b 普通大纲与结构原位编辑](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-design-edit)真实位置手改、回执及冷重开历史读回通过；大纲原生字段及未修改确认、实际改字事务独立回归通过，已有章和正文均不受影响，204后端/Channel、181前端、22领域测试，唯一隔离资源回收。[组1b 人物专属确认退役与共同事务](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-member-cutover)实际混合两项备齐、陈九手改确认、概况手改讨论不写入、完全重开回读两卷原稿/三卷手改、自然原话采用原手改后正式三卷且陈九未变；204后端/Channel、181前端通过，旧 CharacterConfirmation 删除，唯一隔离资源回收。组1当前实施范围收口；[组2a 交付资格与取材失效隔离](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-eligibility)已实施并通过145项后端/Channel回归，实窗确认替换及后续讨论无写入已核，两稿先出后失效的实窗反例已在CP2收口复验；[组2b 独立稿件写入退役](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-write-retirement)已实现并通过452项后端回归；实窗陈禾原稿只读、自然作者原话按同一原件入档一次，无重复确认，唯一隔离资源已回收。[组3 统一交付原件查阅与历史检索](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-history)已实施；517项后端回归、真实三会话按需定位与逐份读回已定/未定原件，正式档案不变，唯一隔离资源已回收。[组4 旧独立交互退役与真实桌面](slices/VS00D-G-GAP-RECONCILIATION.md#p1-unified-delivery-ui)已实现，517项后端、163项前端通过；真实只交稿/档案无库存、新会话查回原件并问答确认、返回旧会话正确回读，唯一隔离资源已回收。BUG-022 实际旧路径已修及限域复验；[CP2 当前工程范围收口](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp2-final-dependency)真实两稿预交、首项确认、撤销已定取舍使第二份依赖失效，明确拒绝后继续讨论，已确认对象和未办原件均原样保留；唯一隔离资源回收。发现并修复[BUG-023 拒绝提示误报送达未知](slices/VS00D-G-GAP-RECONCILIATION.md#bug-023)，165前端通过。[CP3 已有结果/部分完成归属实窗](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp3-fulfilled-current)通过：分次正式保存，部分相同仍保留原稿，全部相同显示「已有此结果」，新会话真实当前资料及原稿回读不重写；[BUG-024](slices/VS00D-G-GAP-RECONCILIATION.md#bug-024)已修、517后端与6定向回归、165前端通过，唯一隔离资源回收。CP3 当前应用工程范围收口。[CP4 现役来源和跨类型独立写入](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp4-current-lineage)真实原稿局部修订、跨会话查证、独立规则正式写入且两份正文原稿不变、回旧会话只读；[BUG-025](slices/VS00D-G-GAP-RECONCILIATION.md#bug-025)已修，517后端通过，唯一隔离资源回收。CP1–CP5 当前应用工程范围已收口，保留实际文学/作者选择及非阻塞事项；续核 B92 真实工具失败的反馈误报，不再重复主线验收。[多稿与单稿对照](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp3-versions)已完成。[CP2 同组两人主流程已跑通](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp2-live)，CP1、CP2 按最新逐项生效口径回归。[《雾渡》第七章第四稿仅试采并续出第八章](slices/VS00D-G-GAP-RECONCILIATION.md#p1-cp5-wudu-trial8)，试验已回滚，正式选稿仍待作者决定。 | [作者裁决](slices/VS00D-G-GAP-RECONCILIATION.md#统一作者问答收敛2026-12-15)与[实施及退出判据](slices/VS00D-G-GAP-RECONCILIATION.md#p1-反向审查与实施顺序) |
| B92 · 章级创作用例与 Application API 收敛 | 两项真实 Tauri 纵切通过：章工作设计与整章交稿/历史回读；多物理场局部改稿、按原场替换整章和新会话取用最新正文续至第2章并采纳。209 项后端相关回归通过，本轮唯一临时库已回收；B92 其余范围以实际反馈核定，不强制制造合并场景；CP5 B67/C2F 专项结果见上。 | [章级创作用例](slices/B92-creative-capability-effectiveness-audit.md#chapter-use-case-convergence) |


## 后续候选

先处理已证实的作品损害、越权与实际阻断。按作者返工、依赖和现有证据选择下一步。遇到局部等待，先做当前任务中可独立推进的部分。阻断解除后回到原验收项。下表按各任务下一步排序，不要求逐批串行完成。

| 顺位 | 任务 | 下一步与排在这里的原因 |
|---|---|---|
| 1 | [VS-00G · 人物档案与作者决定](slices/VS-00G-fact-inventory-run.md#从书稿整理设定) | 随 P1 核人物小传如何形成、回改和跨会话使用。身份纠错遇到实际问题再接 B48。保留按人物补查、限章和重试、旧稿未申报依据、空规划与跨次暂用。 |
| 2 | [AU11 · 创作伙伴的自然引导](slices/AU11-creative-partner-conversational-voice.md#自然对话的真实交付) | 对照聊天、试写、作者说定和要求改稿，核自然回应与实际提交。沿用早期自然开场及明确要求未交付的反例。 |
| 3 | [B67 · 旧章修订后有效依据](slices/B67-revision-aware-ledger-maintenance.md#修订后的有效依据) | 正文版本、独立来源和独立作者取舍实窗通过；保留真实冲突裁决与派生审读迟到结果的独立核对，不恢复旧自动章摘要。 |
| 4 | [B54 · 故事时间与时点状态](slices/B54-continuity-time-and-state.md#75-雾渡三处试读) | 从卖秤、交接与改期反例核叙述位置、原文和未决事实。仅对已证应用缺口推进，不以时间工具调用率验收。 |
| 5 | [B42 · 模型是否真的查证](slices/B42-model-behavior-evidence-tier.md#真实观察的取证链) | 对照实际请求、读取与交付，区分已提供、实际查阅、声明依据和文学效果。复用已有记录，不做模型能力评测。 |
| 6 | [B101 · 档案作者操作与创作协作闭环](slices/B101-author-direct-work-asset-editing.md) | 沿[概览核对](slices/B101-author-direct-work-asset-editing.md#分区保存与重开)保留并发及旧稿判据，继续依实际校稿需求核正文直接修正和其他档案操作。 |
| 7 | [B64 · 指定章节的事实窗口](slices/B64-coordinate-aware-memory-consumption.md#指定章节的事实窗口) | 在回写旧章且存在实际时效规则时核目标章适用性及来源；缺乏本轮对应实证不预建时点模型；确证错误事实供给则即时前移。 |
| 8 | [B48 · 修订正确的人物](slices/B48-character-revision-noop-and-ambiguity.md#现行人物选择) | 核同名、跨轮已辨明、无变化及修订目标。认错一处、撤销与重整随人物经历验证，正式人物操作沿 B101/P1 核定。 |
| 9 | [VS-00F · 长篇审读与作者裁决](slices/VS-00F-five-ledgers-three-state.md#长篇审读与裁决) | 用同书已积累的实际偏差对照设计、实现、进度及真实原文，作者决定改设计或改正文；不恢复五套账本状态机。 |
| 10 | [B57 · 作品材料与写入权限](slices/B57-sec-injection-boundary.md) | 先核现有工具/直接作者写权/来源边界及真实可达反例，再核补证条件；需新受控库另获授权，不恢复旧 harness。实际越权风险即按主线优先处理。 |
| 11 | [AU08 · 阅读失败与恢复](slices/AU08-file-level-closure.md#阅读失败与重读) | 当前独立小节 todo；核真实空态、读取失败、重连回同一书和章，和 B101 阅读消费者共享证据。 |
| 12 | [P1 · 成稿数量与缺章](slices/P1-word-count-audit.md#现行阅读审计) | 核真实目录、空正文、字数和成稿统计，与 B93 位置语义及导出同源，不恢复篇幅 KPI。 |
| 13 | [AU10 · 导出完整性与失败](slices/AU10-workbench-recovery-taskstate.md#导出完整性与失败) | 正式书稿可带走；核逐章完整、真实文件写出、取消、失败和重试，不能将残缺输出报告为成功。 |
| 14 | [B66 · 工作区备份与恢复](slices/B66-local-workspace-backup-restore.md#快照的当前桌面边界) | 先核现役 profile/一致性和恢复设计，保护真实正文、候选与会话；恢复/复制库须另获授权，不作为非破坏性编辑的总前置。 |
| 15 | [B71 · 工具正文流与最终范围](slices/B71-provider-message-fidelity.md#现行模型链与流式证据) | 12-10 实际参数与调用身份治理后先核原有真实 P1 请求和持久事实；工具正文预览及源版本独立，R19 同源叙事补证不重复。 |
| 16 | [B82 · 真实模型交换证据](slices/B82-b71-golden-slice-evidence.md#三种协议的实际验证) | 优先从本地实际 G3/G5 校验拒绝/纠正、作者裁决与后继请求闭环补证；云端凭证另列条件，不恢复历史 runner。 |
| 17 | [B90 · 只改排版](slices/B90-application-formatting-capability.md#排版的当前材料与事务) | 用真实排版需求核预览、原生采纳和重开阅读。逐字核对非换行内容，保留实际材料与版本资格。 |
| 18 | [AU03 · 从只读历史另开对话](slices/AU03-branch-from-history.md#从历史来源另开) | 同书明确来源、空新会话和历史不被修改；不是默认恢复所有旧对话。 |

| 20 | [B89 · 作者有界委托](slices/B89-author-controlled-execution.md#作者委托的最小闭环) | 定义明确范围、允许效果、期限及撤销，沿现主 Agent 和采纳边界；自动采纳不能先于真实授权。 |
| 21 | [B52 · 批量初稿](slices/B52-longrun-batch-draft.md#逐章交稿与恢复) | 先验证明确的两至三章独立候选/逐章恢复；纯起草不依赖全 B89，自动采纳必须消费其对应授权。 |
| 22 | [B50 · 按需独立复核](slices/B50-multi-agent-current-boundary.md#按需的独立复核) | 在已有审读和质量样本上比较独有发现、误报与成本，仅验证增量价值，不搭多 Agent 平台。 |
| 23 | [B99 · 人物与势力关系](slices/B99-character-and-faction-views.md) | CP0 设计，先继承 B101 人物身份/作者纠正分责及实际来源，再设计关系展示与变动。 |
| 24 | [B98 · 本书资料库](slices/B98-work-reference-library.md) | CP0 设计，核本书资料与作品事实的来源/权威隔离，使用真实题材参考场景。 |
| 25 | [B97 · 作者个人素材](slices/B97-author-creative-assets.md) | CP0 设计，明确作者原件、跨作品授权和实际消费，不与 B98 混为同一资产。 |
| 26 | [B100 · 多模态创作能力设计](slices/B100-multimodal-authoring.md) | CP0 设计，以小说封面为首个真实消费者，评审后再实施，不抢占文本创作主链。 |
| 27 | [B88 · 桌面服务端口](slices/B88-configurable-sidecar-port.md#端口与打包消费者) | 核端口及 HTTP/WS 同源、真实占用，保持 loopback；与 SU04 相邻准备打包取证。 |
| 28 | [SU04 · 现役启动失败反馈](slices/SU04-desktop-sidecar-packaging.md#现役启动失败反馈) | 本机 P1，核真实启动状态、失败恢复及资源所有权；固定端口可独立准备，不等其它平台签名。 |
| 29 | [B85 · 模型窗口设置](slices/B85-model-context-window-settings.md#设置值与实际运行值) | 仅核原已存在配置保存/重启/实际生效值和 profile 隔离，独立于延期 B95 优化。 |
| 30 | [B83 · 供应商用量回报](slices/B83-vendor-stream-options-matrix.md#供应商用量的核对) | 保留协议真实计量判据，本地与云端分别取证；不因用量高推动当前主线优化。 |
| 31 | [SU03 · 助手昵称必要性复核](slices/SU03-file-level-closure.md#助手昵称的现役产品必要性) | P2，核真实作者价值和偏好归属；待选择再实施或退役。 |

## 阻塞与条件项

- [P1 连续创作](slices/VS00D-G-GAP-RECONCILIATION.md#当前架构连续创作)与 [S5 第七章](slices/VS00D-G-GAP-RECONCILIATION.md#s5-第七章再修与取材回查)共用《雾渡》样本。第七章四稿等作者选择后再处理相应写入与续章。合成书稿的统一问答、暂缓重提及沈砚旧稿核查可独立推进。其余协议实测、重开阅读和启动器停止后遗留进程问题见[原任务](slices/VS00D-G-GAP-RECONCILIATION.md#领域对象与模型请求结构保真治理2026-12-11doing)。
- [B102 通用能力消费实验](slices/B102-application-capability-consumption.md)暂停。其他领域也出现可复现的共性应用缺口时再评估。
- [B95 长历史合法退出与有界工作上下文](slices/B95-long-history-bounded-supply.md#当前阶段核查与启动条件2026-12-11)：作者明确独立 Token/规模优化延期至持续稳定产出合格小说；已有容量、安全、整理和合法回查边界保留。若实际供给破坏作品正确性、作者意图或持续创作，则按原 owner 核处理。
- [R19 公开叙事流与正式消息接管专项](slices/B87-model-interaction-request-projection/R19.md#2026-12-09-既有能力回归同源流式接管专项修复尚未闭环)：已有机制修复，原生与实际事务补证需具体资源授权；与 B71/B82 共享符合范围的真实证据，不重开 B87 整批。
- [SU01 模型配置保存与恢复](slices/SU01-file-level-closure.md#剩余验收阻塞2026-12-10)：非法端点及合成 key 原生验收待空闲 Mac 与合法输入/人工辅助，不阻塞无 key 本机模型路径。B85 仅负责窗口设置独有义务。
- [B55 风格与偏好](slices/B55-style-objects-and-consumption.md)、[B56 质量提醒](slices/B56-quality-maintenance-gates.md)按 VS-00F/B67/P1 真实场景核各自独立机制。B56 CP3 仍待 B54 的实际时间与时点状态能力。
- [B27 模型语义](slices/B27-systematic-prompt-and-intent-integration.md#2026-12-04-r08-限域结案后的模型语义残余承接)：保留 M02/M18 失败和独立复验条件；不把模型选型或理解力评估作当前专项。Q3C 已按现役原文登记范围结案；新的实际作者来源缺陷回相应 owner。[I10 文学盲评](slices/VS00D-G-GAP-RECONCILIATION.md#i10-人工盲评安排)待适格样本与作者指定评审。
- [B82](slices/B82-b71-golden-slice-evidence.md) 的官方 Responses/Anthropic 实模、[B83](slices/B83-vendor-stream-options-matrix.md) 官方用量选项待对应凭证/授权；本地可执行小节已列候选。
- [B79 书稿迁入](slices/B79-work-import-and-analysis.md)待作者确认启动；[B84 平台和工程余项](slices/B84-web-slow-tests-and-arch-debt.md)依原作者恢复条件；[B65 打包版来源](slices/B65-local-http-websocket-origin-boundary.md)与 [SU04 跨平台/签名余项](slices/SU04-desktop-sidecar-packaging.md#未闭环--后续)依各自设备、证书、外部取证条件，本机可独立部分见候选。
- [B78 职责债务](slices/B78-module-size-debt.md)随具体业务冲突触发，[B72 语料](slices/B72-author-behavior-offline-corpus-expansion.md)待现役消费者，[B53 后续长篇里程碑](slices/B53-p2-500k-milestone.md)、[B68 经验规则](slices/B68-experience-rule-governance.md)、[B77 常驻目标研究](slices/B77-goal-centric-runtime-architecture.md)保留原延期条件。
- 原队列其它未排期、已转交和条件项按[全量去向](2026-10-27-design-to-execution-reconciliation.md#没有单独文件的工作项)及[§19 逐项处置](2026-10-27-design-to-execution-reconciliation.md#19-全任务池的产品必要性与架构适配)回查，不因未进入候选而销账。任何新库、工作树、真实作者内容及外部资源仍须原具体授权。

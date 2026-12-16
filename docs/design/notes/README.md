# Notes

> 状态：讨论备忘录目录。当前设计体系唯一的 notes 落点。

本目录存放设计过程中的对照分析、讨论沉淀和后续 ADR 输入材料。

这些文档不是 ADR，不冻结 schema，也不直接授权实现。若某个结论需要进入代码或承重垂直切面，必须先升级到对应 contract、ADR 或 slice 设计。

## 文档

- [CP1 五十项决定与主 Agent 职责复核](2026-12-16-cp1-agent-responsibility-review.md)（2026-12-16）— 对照愿景、元原则和真实调用，逐项核对创作判断、应用保障、能力复用与验收反例。讨论稿，不授权实现。
- [2026-11-08-session-level-product-deviation.md](2026-11-08-session-level-product-deviation.md) — **产品级偏差诊断（2026-11-08）**：B71 G6 长期不可取证不是压缩小功能问题，而是**会话结构在运行时缺失**——每个 turn 是独立 run、新 run 不继承会话历史（六 run 批次证据），session 退化为展示流；跨轮上下文/观察/义务（D8 类）无 canonical 承载，压缩无对象。含设计意图对照、偏差清单（P0/P1）、根因、影响面与三个修复方向选项（会话级 canonical 事实源 / 过渡 / 重新定义产品），待作者裁决。**不授权实现**。
- [2026-10-26-story-timeline-management.md](2026-10-26-story-timeline-management.md) — 作者提出的后续时间线管理需求：核心为创作模型持续掌握跨章时间推进及当前故事时点，实际进入写作上下文、避免连续性错误；关联故事时间与叙述顺序、人物状态及三态对账，任务承接见 [B54](../../../tasks/slices/B54-continuity-time-and-state.md)，仍按通用求证与真实需求条件推进。
- `2026-10-08-agentic-business-scenario-audit.md` — 作者资料、存档、待采纳、长会话与重传的 Agentic/App 审计；BIZ-01–05 已修并验收，BIZ-06 引导风险的后续收口见 Q1B 原任务，不按历史索引重开。

- `2026-08-30-stage-session-archive-loop.md` — Stage 真实使用分析：「存档」意图五连击死循环（judgment 语义理解全对但能力表无写入承接→误选只读 work_archive_read→静默失败+引导复踏；D8a 能力真空/D8b 命名诱导/D8c 谎报族新例；历史 trace 撞号与 DeepSeek 400 两族确认已修）。修向 ①prompt 澄清+判例 ②诚实反馈带候选 ③采纳引导能力。**不授权实现**。
- `2026-08-26-m6-gptoss-contrast.md` — M6/M7 对照狗粮总报告（gpt-oss-120b vs qwen3.8-27b 两形态，同任务同刻度）：M6=gpt-oss 30 分钟全绿收官；§3b 归因（公榜 qwen 智力碾压 vs 实测反差=量化不对称+运行形态；产码零模型名分支）；M7=Q8+关思考公平对照（writer 78.6s 可用但续写坐标判定系统性退化 15 次误判、4h02m、2 章 skip、盘点未触发）；终版建议=全局直切 gpt-oss（零表），qwen 残余价值待两书文学盲评。**不授权实现**。
- `2026-08-25-m5-dogfood-observations.md` — M5 节拍狗粮观察报告（qwen3.8-27b 首次思考型长跑收官）：16 章 19339 有效字导出 ✓；观察清单销账（两使命 20/20 与 3/4、判断探索翼开火、carry 三分四大 empty 照妖 seed 真空、五账运转、writer 中位 532s 重尾撞阀 24%、盘点 3/3 败）；「主角」元词泄漏因果链；当夜产品缺陷 3 修 + runner 九针与工程判例；产品债 D1-D6 登记待作者拍板。**不授权实现**。
- `2026-08-11-establish-carry-process-write-pipeline.md` — 设立→携带→处理→写作方向四层体系（用户定型,「prompt 即状态函数」续篇：携带是选参、处理是求值、写作方向是输出）：四层现状盘点（设立半建且缺预期语义/携带五通道碎片化/处理层真空最大——正文直写零写前探索、模型推理只在盘点审读两个离线回路/方向静态而状态流动）;三判定原则（预期归对象自己不设全局常数、语义判断归模型落账归作者、携带按相关性）;后续刀指向（写前推理层=候选下一大 slice、携带层统一）。刀④伏笔预期分析为首个例证。**不授权实现**。
- `2026-07-29-container-utilization-survey.md` — 结构化容器空转全表排查（NEXT Order 8）：25 张业务表 ×（schema 字段丰富度 / 生产写入路径 / 三库标本实测 / 消费侧读取）四维矩阵。**结论推翻了"根因统一为规划层不产结构化事实"的初始假设**——实为四把不同的刀：R1 规划层不产结构化事实（只解释 volumes/scenes/arc 账）、R2 自由创作只产两种 artifact（更大的一块，连带 mutations/memory_items 类型维度坍缩）、R3 设计留位但消费面从未接线、R4 整表从未接线（workspaces/versions/prose_search_index）。重要证伪：`chapters.plan_direction` 完全健康（105/105 九字段全填），GAP-03 关闭属实。含独立抽验表与未证实事项登记。作为「规划层结构化生产」刀的候选排序输入，**不授权实现**。
- `2026-07-22-prompt-as-function-of-state.md` — Prompt 即状态函数（用户确认的 AI 指令体系完整完善方向）：三维度=结构体系（目录 SSOT/六段骨架/模型口径库/逐 prompt 探针）+状态感知（强制三件套/缺席行为学/承重事实清单 manifest）+回路闭合（设计负债规则族/设定盘点提案/默认设定三档边界）；M3 跑中实锤为证（收官循环/call2 登记误判/50 章地基事实真空）；两拍板点待定（工作假定层/盘点触发形态）。作为 UA01-agentic-loop-prompt-hardening 架构层与设计负债+盘点 slice 输入。
- `2026-07-15-judgment-driven-interactive-loop.md` — 判断驱动交互循环（用户方向拍板）：对话/交互式创作从"计划驱动"改为"机械准备 + 模型判断① / ② + 用户裁决出口"的真循环，计划驱动收窄为长任务路线图域（N-PLAN 适用域改写）；判断协议三方案对比（推荐 B：判断两段式 + 直接回复内联，简单对话 2 次调用）；与 ADR-0021/0022/0023、S1-S7、D 系、N-NARR 的资产映射与 CP0-CP5 路线；§5a 探索能力域两翼（用户确认必须）：内部检索（工具箱+作品事实索引+预算）与外部网络搜索（带来源设定候选、tentative 采纳门、网络授权边界、SearchProvider 抽象）。作为 ADR-0025 输入。
- `2026-07-15-dialogue-flow-decision-surface-review.md` — 对话流诊断与决策面收口梳理：卡片契约三方失联事实清单（契约 10 / 后端 3 / 前端 9）、决策面已迁出 ui_cards 的七行盘点表 → 方案 C「决策面注册表」契约修订提案（ui_cards 收缩为信息通告 lane、补 clarification/awaiting_author 决策面、schema 治理进闸门），并把丝滑度问题挂接到 ADR-0023 调用经济学与 2026-07-01 推理流 UI。作为 07 §4 / VS-05 §4 修订与后续 ADR 输入。
- `2026-07-05-agentic-verification-system.md` — Agentic 模式测试验证体系调研与演进方案：现状五层模型盘点 + 八缺口实证（stub/真实模型行为鸿沟、口径脆弱、live 空置、纵向缺档、语料缺失等）→ 金字塔扩展设计（MBC 模型行为契约探针 / 语料回放回归 / 断言三分级 / 故障矩阵 / mini-dogfood 入 release-real-llm 层 / I10 制度化），CP0-CP4 分期。作为 quality 体系扩展与 docs/engineering 规范输入。
- `2026-07-04-agentic-loop-plan-driven-execution.md` — Agentic loop 计划驱动执行设计（探索）：计划由模型起草并作为活文档修订、观察后先确定性核对、命中偏离信号（D1-D7）才做 evaluate+replan 合并调用；调用经济学目标（conversation 7→≈3 / prose 6→4）、协议鲁棒性两级方案、与 ADR-0021/0022 关系及 CP 切分。作为 ADR-0023 输入。
- `2026-07-01-agentic-loop-reasoning-stream-ui.md` — 「彻底 agentic loop」推理流 UI 交互设计（UI 先行探索）：叙事措辞归模型、结构骨架归 app；对应将建原型 `46§9-agentic-loop-reasoning-flow`，并作为 loop 语义 ADR 输入。
- `2026-05-02-claude-code-runtime-lessons.md` — Claude Code 与 runtime、扩展性、权限、agent package、replay 的对照讨论。
- `2026-05-01-llm-call-logging-design.md` — LLM HTTP 调用日志设计（原 `docs/superpowers/specs/`，2026-06-14 迁入；对应实现 slice `tasks/slices/VS-018-llm-call-logging.md`）。


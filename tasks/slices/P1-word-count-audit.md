# P1 Word Count Audit / 10 万字最小长篇正文有效字数审计

- 状态：**todo（恢复现行阅读投影的数量审计）**。执行入口见[现行阅读审计](#现行阅读审计)。
- 历史登记：blocked（checkpoint A 闭环；B/C CP0/CP1 实现+artifact writer 完成；真实 Tauri 页面被 stale banner 语义阻断，待 AU08/投影新鲜度消费修复后复跑）
- 类型：Product Slice / Novel Output Milestone P1
- 来源：`docs/product/novel-output-milestones.md` §2 统计口径、§3 阶段目标、§4.1 数量标准、§5 P1 Done、§7 #4、§8 验收产物；`docs/product/user-journeys.md` Journey D7 / G / J；`tasks/slices/P1-chapter-adoption-reading.md`「后续 checkpoint（未做）」。
- 当前目标：在已采纳正文的真实阅读投影中如实呈现字数、章节完整性、计划未成稿与真实重复；文学有效性不由篇幅判定。原单章/总字数达标门槛及短章告警不得恢复，现役范围依[愿景 §2.5](../../docs/design/00-vision-and-engineering-roadmap.md#25-文学创作元原则有效场景优先篇幅自然形成2026-12-10-作者裁决)。

---

## 现行阅读审计

**四层落实与验收**　同书有已写章、预留位置和作者有意跳过的章节，统计成稿范围。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创解释数字时区分字符定位、有效字及文学完成度。 | 统计本身无需模型。未设单章字数门槛，不把合法跳写判成损坏。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 复用正式阅读统计。若主创经 [05](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-structure) 查数量，核实返回口径。 | 应用计算可独立复核，模型口头估计不能代替正式统计。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 按相同书、目录快照和正式正文标出已写、空位与缺失。 | 待审稿不计入，正式修订后概览与目录更新。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 核实原文来源和实际范围，读取失败不冒充零字。 | 逐章合计与全书结果一致，已写但未能读取的章单独说明。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　用含标点、换行的原文独立计数，对照界面和实际导出。保留 155 字符与 128 有效字的例子，另查多章和缺章。

2026-12-13 [《西门听钟》实证](VS-00G-fact-inventory-run.md#全书规划暂定动机与当前可用动作)。同一章含标点与换行共 155 个字符，有效字 128。目录、概览及模型实际读取的统计相同；模型只读概况和目录时曾误报 155 字。保留原文定位与有效字数各自的用途，不能从模型答复推断统计结果。未覆盖整书缺章与导出审计。

2026-12-10 作者裁决后核 HEAD `4317a00e`：现 `ReadingProjectionRepo` 的 toc 只提供同源正式正文 `word_count`、`has_prose`、真实章位与场位等，无旧 audit/short/meets_threshold 产出；`ProseText.present?` 按实际非空文本判断，`ProseWordCount` 仅确定性计量。现前端 ReadingCanvas/ReadingTocSidebar 展示实际字数，不存在旧短章达标消费者。因此不新建或恢复 NovelMilestone/ProseAudit 阈值与短章标记。复用当前读口核计划未成稿、空正文、真实重复及导出一致性；作者明确跳写不自动判为目录损坏，未给计划的作品保持缺章率不适用。短而有完整叙事作用的章节应正常阅读与采纳；长但无实际表达价值的文字不能靠字数通过文学审读，亦不自动删改作者原文。只在真实消费者和样本拉动时补必要完整性能力，不将其升级为文学评分系统。原 banner 的失败与旧审计验收证据保留，§1及后文是历史任务设计/证据，不作为现役硬门槛、兼容或旧 driver 恢复清单。

## 1. 产品目标

P1 已经能：生成章节计划 → 生成正文草稿 → 采纳进入作品事实 → ReadingMode 阅读 → 显示有效字数（`ProseWordCount` + reading projection）。

但「显示字数」不等于「能验收质量」。`docs/product/novel-output-milestones.md` §4.1 要求：总字数达标、单章达标、缺章率 0、空章/重复章 0。本 slice 把这些标准从"验收文档里的口径"变成"产品里可见的审计结果"：

- 每章被判定为 空章 / 短章 / 达标。
- 作品被判定为是否达到 P1 门槛。
- 阅读消费者对短章/空章给出可见标记，而不是只显示一个字数数字让作者自己心算。

口径冻结于 milestones §2/§3，统计必须确定性，禁止 LLM 自报（沿用 `ProseWordCount` 已有约束）。

---

## 2. 开工检查（承重 slice 6 项）

- **Contract**：消费 milestones §3 阈值（P1：单章≥1,000、总≥100,000）冻结为 `NovelDomain.NovelMilestone`；新增 `NovelDomain.ProseAudit` 章节/作品审计结果结构；reading projection toc 的 `volumes[].chapters[]` 新增 `audit_status`，toc 顶层新增 `audit` 汇总；前端 `TocData` 对应扩展。沿用 `ProseWordCount.count/1` 口径不变。
- **Invariant**：审计只针对**已采纳正文有效字数**（与现有 `word_count` 同源，每场景取最新版本、tentative/章节计划/摘要不计入）；判定确定性、可复算、禁 LLM 自报；新增字段只增不破坏现有 toc 形状（向后兼容）。
- **Boundary**：切过 `novel_domain`（纯函数判定）→ `novel_persistence`（reading projection 聚合附审计）→ `novel_application`（DTO）→ `novel_web`（Channel `get_toc` payload）→ frontend（ReadingMode 标记/达标进度）。**不修改** `novel_agent`；不让前端自行计算字数或门槛（判定 SSOT 在后端 domain）。
- **Consumer**：第一真实消费者 = **ReadingMode**（真实产品入口 `App.tsx → ReadingMode`）：目录章节项对空章/短章显示标记；顶栏显示 P1 达标进度。`WorkArchive` 统计区同口径为后续 checkpoint，不在本次。
- **Proof**：domain 单测（章节状态 + 作品汇总 + 边界）、persistence toc 审计回归、channel `get_toc` payload 回归、前端 `readingProjection`/`ReadingMode` 组件测试；外部 Tauri 自动化驱动真实页面。
- **Acceptance Driver**：`bash scripts/tauri_slice_verify.sh p1-word-count-audit`，外部 Playwright 操作真实工作台：生成一段 <1000 字的正文草稿 → 采纳 → 打开 ReadingMode → 断言目录该章显示「短章」标记、顶栏显示 P1 未达标进度。产品代码**不新增任何验收感知逻辑**（标记由真实 `audit_status` 驱动，是真实产品能力）。验收产物 `artifacts/novel-output/p1-word-count-audit/word-count.json` 由外部 verifier 输出，不进生产路径。

---

## 3. 完整范围与 checkpoint 划分

本 slice 的**完整验收范围**（milestones §4.1 / §5 / §8）：

1. 空章（有效字数 = 0）检测
2. 短章（有效字数 < 阶段下限）检测
3. 单章门槛 + 总字数门槛判定（P1：≥1,000 / ≥100,000）
4. 重复段落 / 重复章检测
5. 缺章率检测
6. `artifacts/novel-output/<milestone-id>/word-count.json` 验收产物

**checkpoint A（本次）**：覆盖 1 / 2 / 3，并由 ReadingMode 真实消费 + Tauri 场景化验收；word-count.json 产物由 verifier 先产出基础版（总字数、各章字数与状态、是否达标）。

**checkpoint B（slice 内下一步，非范围外）**：4 重复段落/重复章检测（确定性段落比对）。

**checkpoint C（slice 内下一步，非范围外）**：5 缺章率（依赖章节计划 seq 与已采纳章节比对）+ word-count.json 补全缺章/重复维度。

> 说明：4/5/6 是本 slice 计划内后果，未在 checkpoint A 覆盖只表示"下一 checkpoint"，不是"范围外"。导出（P1-export-minimum）与 10 万字狗粮（P1-100k-dogfood-run）是 milestones §7 的**独立后续 slice**，不属本 slice。

---

## 4. 最小闭环（checkpoint A）

```text
已采纳若干章正文（含至少一章 <1000 字）
→ ReadingProjectionRepo.toc 计算每章有效字数
→ NovelDomain.ProseAudit 判定每章 empty/short/ok + 作品汇总 + 是否达 P1 门槛
→ DTO / Channel get_toc 透传 audit
→ ReadingMode 目录对短章/空章显示标记，顶栏显示 P1 达标进度
→ 外部 Tauri 驱动真实页面断言标记与进度可见
```

---

## 5. 非目标

- 不做重复段落检测（checkpoint B）。
- 不做缺章率（checkpoint C）。
- 不做全书导出（P1-export-minimum，独立 slice）。
- 不做 10 万字真实产出（P1-100k-dogfood-run，独立 slice）。
- 不让前端计算门槛或字数；判定 SSOT 在 domain。
- 不修改 `ProseWordCount` 的字数口径。

---

## 6. 进度

### checkpoint A — 空章/短章/门槛判定 + ReadingMode 消费（已闭环，2026-05-31，确定性 Tauri 通过）

- **domain**：`NovelDomain.NovelMilestone`（冻结 milestones §3 四阶段阈值，P1=单章≥1000/总≥100000）+ `NovelDomain.ProseAudit`（`chapter_status/2` 判定 empty/short/ok，`summarize/2` 作品汇总 + `meets_threshold`）。13 单测。
- **persistence**：`ReadingProjectionRepo.toc` 复用 `ProseAudit.summarize` 算作品 audit，`annotate_audit_status` 给每章附 `audit_status`；新增字段不破坏现有 toc 形状。3 回归测试。
- **application/channel**：`ReadingProjectionService.toc` DTO 带 audit；`get_toc` payload 透传 + 日志加 audit 摘要；channel 回归断言 lobby audit 透传（stage/min/target/meets_threshold）。
- **frontend**：`socket.ts` 加 `WorkAudit`/`ChapterAuditStatus`；`readingProjection.ts` 归一 audit + 章节 status（旧 payload 缺省安全）；`ReadingMode` 目录短章/空章标记 + 顶栏 P1 达标进度；`copy.ts` 集中文案；4 个 readingProjection 单测。
- **门禁**：后端 631 测试 0 failures、xref 无循环、arch、I1/I2/I3、credo 0 issues；前端 typecheck/lint/test(176)、frontend_audit(exit 0)、design_trace 100%。本次引入的唯一 touched-file finding（credo nesting at reading_projection_repo.ex）已修。
- **外部 Tauri 验收（确定性 provider）通过**：`bash scripts/tauri_slice_verify.sh p1-word-count-audit`。真实工作台生成并采纳一个 168 字（<1000）短章 → ReadingMode 目录标「短章」、顶栏显示「P1 进度 168 / 100,000 字」非「已达 P1 目标」。证据 `artifacts/slice-verify/p1-word-count-audit-tauri/summary.json`（`short_chapter_marked=true`、`milestone_met=false`、11 条 assertions 含 `sub_1000_word_chapter_marked_short_in_toc` / `p1_milestone_progress_visible_not_met`）+ 产物 `artifacts/novel-output/p1-word-count-audit/word-count.json`。

### checkpoint B C（未做，slice 内后续，非范围外）

- 状态：**todo（2026-10-30 明确既有 B/C 的排期入口；checkpoint A 历史完成记录不变，B/C 未实施）**。
- **B**：重复段落 / 重复章检测（确定性段落比对）。
- **C**：缺章率（章节计划 seq 与已采纳章节比对）+ word-count.json 补全缺章/重复维度。
- 下一步：依据原 §3/§4 范围与 [全量对账 E06](../2026-10-27-design-to-execution-reconciliation.md#45-其余任务)，核对当前章身份、计划/采纳来源、ReadingMode audit 与已有统计器，冻结确定性比对、计划范围及缺失/重复计算口径；先区分已存在的 runner 统计与尚缺的产品消费者。
- 完整后果：B/C 统计须进入本 slice 的真实阅读/审计消费面及 `word-count.json`，保留来源、范围与一致计算口径；补正常、重复、缺章、空作品与修订后重算的局部验证及外部真实页面证据。仅输出 runner 报告不能关闭原 ReadingMode 闭环，审计不得修改正文或采纳事实。
- 边界：复用已有章节/投影身份与 P1 阈值；实现前补齐该 checkpoint 七问和 driver。§7 的质量门归属/P2 阈值设计债仍按原条件，本项不自动增加采纳阻断、不宣称文学收益、不重跑十万字或另建统计真源。
- 独立后续 slice（非本 slice）：P1-export-minimum、P1-100k-dogfood-run。

---

## 7. 已知设计债（review 发现，按"质量放后"暂挂）

依据 v3 复用边界（`engineering/quality-gates.md` §4 + `engineering/architecture-guardrails.md` line 38 显式复用 v2 `31-novel-quality-gates.md` + ADR-0012）做的对齐 review，本 checkpoint 有三处与 v3/v2 设计的偏差，经用户决策「质量放后面」暂挂，不在当前阶段重构：

- **F1（语义归属，中）**：短章/空章/字数门槛在设计上属「小说质量门禁」（v2 31 `serialization_retention`/`pacing` → `quality_finding`，ADR-0012 投影到 `warning_card`）。当前实现为 reading projection 派生字段（`audit`/`audit_status`）+ ReadingMode 内联 badge，违反 `v3-quality-gates` §4.3「质量发现不能直接…刷新阅读投影」的分离原则。后果：`audit_status` 无 severity/action/can_override，进不了 adoption risk、不能 BLOCK/CONFIRM。未来若需"短章提示补写 / 阻断低质量章采纳"，应收敛到 `quality_finding` + policy + `warning_card`，从 reading projection 解耦。**当前合规依据**：`v3-quality-gates` §4.2 明确首批不要求完整运行质量门、line 200「完整质量门禁后续 creative quality slice 逐步进入」，故 P1 展示型审计可接受。
- **F2（阶段硬编码，低）**：`ReadingProjectionRepo` 的 `@audit_stage :p1` 写死。阶段应来自 work 级目标里程碑配置（v2 31 §7 阶段默认门禁 + milestones §3 分阶段阈值）。P2+ work 会用 P1 阈值（1000）错判。当前只有 P1，暂可接受。
- **F3（read model 偏离，低）**：既有 reading projection toc 实现（非本次引入）未遵循 v2 ADR-0009 最小字段集（无 `source_revision_refs`/`projection_status`/`toc_id`）；v3 ADR-0016 又「不冻结最终 projection read model」。故加 audit 字段不违反任何已冻结契约，但若未来对齐 ADR-0009 / 冻结 projection read model，audit 字段应一并纳入设计。

### checkpoint B/C CP0 口径冻结（2026-10-31）

**现有事实**
- `ProseAudit.summarize/2` 仅接收各已采纳章有效字数，输出 total/chapter counts/empty/short/ok/meets_threshold；`ReadingProjectionRepo.toc` 只对已采纳章节标注 audit_status。
- 无重复段落/重复章统计，无计划 seq 与已采纳章缺失率；`word-count.json` 由外部 verifier 产出基础版。

**B 重复段落/重复章定义（确定性，无模型）**
1. 段落切分：对每章已采纳正文按空行（`\n\s*\n`）切段，逐段 `trim`、内部连续空白归一为单空格、去掉纯标点空段；段文本为空不参与。
2. 段落指纹：归一化文本的 SHA-256；同一指纹在同一章内重复只记一次章内重复，跨章出现记一次跨章重复（按不同章计数，不按出现次数膨胀）。
3. 重复章：两章归一化全文 SHA-256 相同（trim+空白归一+换行归一）→ duplicate chapter 对；仅同作品、已采纳正文参与。
4. 输出（只读审计，不阻断采纳）：
   - `duplicate_paragraph_count`：跨章重复指纹数（unique fingerprint with >1 chapters）
   - `duplicate_paragraph_chapter_pairs`：供 why/审计溯源的有界摘要（最多 20 对，含章 id/seq/fingerprint 前缀）
   - `duplicate_chapter_count` / `duplicate_chapter_pairs`（同上，有界）
5. 不修改正文/采纳事实；不把重复当错误自动删除；只作为 P1 审计信号。

**C 缺章率定义（确定性）**
- 计划范围：当前作品章节计划中 status 非 ARCHIVED 的 seq 集合（含已规划未写章）。
- 已采纳范围：reading projection 中含已采纳正文的章节 seq。
- `missing_chapter_count = |planned_seq - accepted_seq|`；`missing_chapter_rate = missing/count(planned_seq)`（planned=0 时为 0 且 `missing_not_applicable=true`，不伪造 0% 达标）。
- 输出进 `audit`：`planned_chapter_count`、`missing_chapter_count`、`missing_chapter_rate`(float 0..1)、`duplicate_*` 字段；`meets_threshold` 不因新字段改变（P1 门槛口径仍按 milestones，缺章/重复作为独立审计维度展示，是否升为硬门槛需作者后续裁决）。

**消费面**
- `ReadingProjectionRepo.toc` 的 `audit` 增字段；`ReadingProjectionService`/`get_toc` 透传；ReadingMode 顶栏显示缺章/重复审计摘要（真实产品能力，无验收 hook）。
- `word-count.json` 外部 verifier 补 `chapter_audit`、`duplicate`、`missing` 维度；不写生产路径。

**CP1 实施顺序**：domain 纯函数 + 单测 → persistence toc/审计 + 回归 → DTO/channel → ReadingMode 展示/单测 → verifier/artifact → Tauri 页面场景。；不修改字数口径与 P1 阈值。

### checkpoint B/C CP1 实施记录（2026-10-31，partial）

- domain `ProseAudit.duplicate_analysis/1`：空行切段、trim/空白归一、SHA-256；跨章重复段落按不同章去重；重复章按全文归一化 hash；pair 摘要上限 20；纯标点/空段不参与。11 个 domain 测试（含空白差异/同章重复/空内容）。
- domain `ProseAudit.missing_analysis/2`：planned seq vs accepted seq 差集/rate；planned=0 明确 `missing_not_applicable=true`，不伪造达标；非法 seq 过滤去重。
- persistence `ReadingProjectionRepo.toc`：读取已采纳正文按章聚合，audit merge duplicate + missing 字段；新增投影测试（重复段落 2、重复章 1、缺章 1/3）。
- frontend：`WorkAudit` 新字段、`ReadingWorkAudit` 归一、ReadingMode 顶栏显示缺章/重复摘要（copy 集中、CSS module）；readingProjection audit 单测。
- 门禁：domain/persistence tests、全量 backend **1056/0**、frontend **654/654** + typecheck/lint。
- **仍缺**：真实 Tauri 页面证据；`meets_threshold` 未因新维度改变（硬门槛需作者裁决）。外部 artifact writer 已加入 p1 driver：真实 get_toc 回复必须带 duplicate/missing 字段、ReadingMode 必须显示缺章摘要，命中后写 `artifacts/novel-output/p1-word-count-audit/word-count.json`。未改 P1 阈值/字数口径。

### checkpoint B/C 页面尝试（2026-10-31）

- 已扩展 `driveP1WordCountAudit`：读取真实 `get_toc` 回复的 audit，断言 `planned_chapter_count/duplicate_paragraph_count/duplicate_chapter_count/missing_chapter_count` 齐全、页面显示「缺章」摘要，并写 word-count.json。
- 运行 `p1-word-count-audit` 一次：在共享 `driveP1ChapterAdoptionReading` 的既有断言处失败——「Reading mode did not show the stale projection banner after adoption」。这是 AU08 projection stale banner 的时序断言（adoption 后 STALE 横幅），发生在新增审计断言之前，尚未进入 B/C 验证。
- 未重复盲跑、未放宽 stale 断言；需先定位该共享 driver 的 STALE 横幅时序/选择器问题（可能是 refetch 完成后 banner 已消失的既有 flake），再运行 B/C 页面证据。

### checkpoint B/C 页面阻塞（2026-10-31）

- `p1-word-count-audit` 两次运行均在共享 base driver 的既有断言失败：
  「Reading mode did not show the stale projection banner after adoption」。
- 同因 2 次，按预算停止。adoption turn 的 `projection_refresh_status` 断言通过（STALE），
  但 ReadingMode 未显示 stale banner：四态由 TanStack Query 客户端状态派生，
  首次进入阅读模式触发 `refetchOnMount: always`，数据到达后 `isStale=false`/无 data 旧值，
  因此 banner 不出现——即 **AU08 CP0 已登记的产品缺口**（服务端 projection refresh 状态
  未被消费，四态不是权威事实），不是本次 audit 字段的问题。
- 未放宽 stale 断言、未重复盲跑；解除依赖：AU08 投影新鲜度/ STALE 语义消费修复，或
  独立确认该断言口径应由服务端 refresh status 驱动后重锚 driver。
- B/C 后端/前端/artifact writer 代码保留，待页面可跑后补证据；不改 P1 阈值。

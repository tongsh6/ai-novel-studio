# AU08 File-Level Closure

- 状态：done
- 类型：Acceptance Slice / Projection Slice / UI Contract Slice
- 启动日期：2026-06-21

## 阅读失败与重读

**四层落实与验收**　阅读中切换同名章节，遇到断连后重读。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 阅读页由作者直接操作，不需要主创生成补文。 | 空章和失败各有真实说明，旧正文不会冒充本次内容。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 按真实目录与正式阅读入口加载，不要求调用模型。 | 已有 [07](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-chapter) 取材记录可对照同一章，不能代替阅读界面成功。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 只依据当前书、所选章和正式版本恢复阅读位置。 | 切书、重连、重开后读对原章，预览和未采用稿不混入。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 区分空正文、未连接及查询失败，丢弃不再对应当前选择的迟到显示。 | 错误可见且可重读，不因请求失败写空原章。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　外部驱动真实阅读页，对比目录、正式原文、失败重读及另一作品。同一版本交给[导出](AU10-workbench-recovery-taskstate.md)核对，历史批次通过不代签本项。

原批次 done，现行独立核对项 todo。ReadingScreen 从 readingProjectionQuery 取本书目录和选定章，WorkspaceChannel 作用域限定实际读取。连接中断或查询失败时要呈现真实失败，重新连接后能读回同一章节，不能让旧请求覆盖另一作品。成功采纳后的阅读刷新可复用 R19，错误、空正文和未连接的差异仍需当前原生窗口分别核。

## 成品正文展示（2026-12-11）

**done（2026-12-11，仅成品场信息展示专项；单场真实原生复验及多场/空场直接验证通过，历史 AU08 done 不改写）**。真实《雾渡》阅读模式曾显示章《归》与额外 AXHeading「灵堂」。查 `ReadingCanvas.tsx` 直接渲染 scene.title；现后端 `ReadingProjectionRepo.chapter_projection` 已提供 `ProseText.join(scenes)` 的章 content，导出 `ExportDocument.chapter_prose` 同规则，前端 schema 却丢掉章 content 并重按场展示。现按 [27 §9](../../docs/design/domain/27-reading-projection.md#9-reading_projection_chapter) / [44 §3](../../docs/design/ui/44-reading-mode.md#3-核心原则阅读独立于创作) 纠偏：前端直接消费现有章 content/has_prose，移除无消费者的阅读场显示、对应文案/CSS 与重复投影；不修改场/位置/稿件数据、服务端创作读口、导出格式、模型或数据库。正例：真实章题与正文同源，任意真实场名不插入；多场按后端正文顺序与分隔符呈现，未写场不出现，作者正文实际小标题、符号及自然段保留；无正文只显示章级空态，缺失/失败按原请求边界。反例：不得通过过滤命名或删除场实体达成，不允许候选内容、空场占位混入，不能按字数判正文存在。历史 B21 的计划场名/身份义务仍有效，其旧阅读标题可见断言由本现役产品裁决覆盖，不恢复历史 driver 或改写签收。

**本次实际验证（基线 `c6cb65e5`，当前修改）**：`pnpm typecheck`、`pnpm lint`、14文件100/100前端测试、CoreDomain/ReadingSlotProjection 无库10/10、arch_check、diff check 全通过。新的直接渲染测试证明已有完整章 content 保持实际顺序与场间双换行、不插入场名或空场提示、作者正文小标题与实际符号（U+FEFF）保留、零有效字标点正文仍展示、缺 content 不能用旧 scenes 回退、无正文仅章级空态；导出测试核真实多场拼合和标题隔离。真实 Mac Tauri dev（独占 profile p1-clean-reading、既有 dev 库）进入同一《雾渡》阅读模式；未发作者输入。完整 AX 观察176节点（上限256），AXHeading 仅「第1章 归」，卷目录仍「第1卷 第一卷」，全书及本章2579有效字；真实开头「船在雁回泗外停了半个时辰，雾才让开一条缝。」及两处上次修订段落（本想等你回来、窗是开着的）均可见。场标题「灵堂」不再作为阅读标题；原文实际提及灵堂仍保留。独立只读核验：正式稿341414a9-ab28-4df4-b9fe-6eaf847dcd91 ACCEPTED，正文3170字符 SHA256 `228ca5462765b97d5276f64a63965ac9ea40f0f5643604ae0b02e5cc5c20c64d` 与启动前一致，场 e63e2611-fb3c-4938-8501-e7e23945914c 名称仍「灵堂」，1卷1章1场、2历史稿、0记忆、7 Run 数量不变。无生成请求、新库、工作树或作品修改。停止本轮独占 launcher/BEAM/Tauri 79336/79347/79379，4657/5768、独占 profile、临时 override、WAL/SHM 全释放，共享 Splash89914/8000 保留。未执行多场真实原生、真实文件导出或全量有库测试，不能将直接测试代签这些独立场景；P1 后续多场自然创作再实证，不为本专项新建书稿/测试库。仅本展示问题关闭，阅读异常重读、全书导出等其它义务不代签。

## 1. 用户 / 系统目标

把 `docs/design/acceptance/author/AU-08-reading-mode.md` 从 2026-05 的 mock/缺 handler 旧结论推进到当前 checkout 的文件级可交付状态：逐场景对账真实 Reading Projection 链路、补 quality manifest 入口、把未闭合的 projection refresh 状态机登记为 P1 后续，而不是把单个历史 checkpoint 当成 AU-08 全量完成。

## 2. 开工检查

- Contract: `docs/design/acceptance/author/AU-08-reading-mode.md`；`docs/design/acceptance/SCENARIO-BLUEPRINT.md` 的“采纳到阅读投影”；`docs/design/contracts/VS-04-adoption-boundary-contract-pack.md`；`docs/design/adr/ADR-0016-projection-hint-ui-v3.md`；`docs/design/ui/44-reading-mode.md`；新增 `quality/acceptance/scenarios/p1-*.yml`。
- Invariant: 已采纳正文才进入 Reading Projection；pending/未采纳内容不进入 TOC/正文；TOC/正文按 `work_id` 隔离；ProjectionHint 不授权写 production state；阅读模式不得展示 mock 为真实作品。
- Boundary: 本 checkpoint 只改外部 harness / verifier、quality manifest、docs 和 tasks。生产 `frontend/src` 与 umbrella app runtime 不改；不新增验收 env/query/localStorage/DOM hook；不把 fixture provider 注册进 production runtime。
- Consumer: `bash scripts/quality_accept.sh p1-chapter-adoption-reading --surface tauri`、`p1-chapter-edit-then-accept`、`p1-word-count-audit`、`p1-chapter-expansion-multichapter`、`p1-export-minimum`；AU-08 文件级审计矩阵。
- Proof: `pnpm --dir frontend test -- --run frontend/slice-verify/native-tauri-verifier.test.mjs`；新增/复跑 quality acceptance；`bash scripts/quality_manifest_check.sh`；`bash scripts/task_done.sh`；`bash scripts/ai_static_scan.sh --top 10`。
- Acceptance Driver: `bash scripts/tauri_slice_verify.sh p1-chapter-adoption-reading` 证明采纳后正文、字数和 STALE banner；`p1-chapter-edit-then-accept` 证明编辑后采纳；`p1-word-count-audit` 证明短章/P1 进度；`p1-chapter-expansion-multichapter` 证明多章归属、目录点击和空章诚实显示；`p1-export-minimum` 证明导出读取已采纳事实。产品代码新增验收感知逻辑：no。

## 3. 涉及范围

| App / Area | 是否涉及 | 说明 |
|---|---|---|
| novel_foundation | no | 未改 |
| novel_domain | no | 未改 |
| novel_agent | no | 未改 |
| novel_application | no | 未改 |
| novel_persistence | no | 未改 |
| novel_web | no | 未改 |
| frontend | yes | 只改 `frontend/slice-verify` 外部 driver / verifier / verifier tests |
| scripts | yes | 只改验收 harness：`scripts/tauri_slice_verify.sh` 的 Tauri 配置同步改为内容变化时才覆盖，避免 watcher 因无效 mtime 变化重启 |
| docs/design | yes | 更新 AU-08、SCENARIO-BLUEPRINT、acceptance README、project ledger |
| quality | yes | 新增 P1 Reading Projection quality manifests 并登记总表 |
| tasks | yes | 新增 AU-08 文件级收口记录并更新 slice 索引 |

## 4. 任务清单

| # | 任务 | Status | 备注 |
|---|---|---|---|
| T1 | 重新审计 AU-08 当前实现、测试、Tauri artifacts 与质量入口 | done | 旧 mock/缺 handler 口径已被当前实现取代 |
| T2 | 补强 Tauri verifier：采纳后 STALE banner；多章 TOC 点击；空章诚实显示 | done | 只改外部 harness，不改 production UI |
| T3 | 新增 P1 Reading Projection quality manifests 并登记索引 | done | `p1-chapter-adoption-reading` 等 5 个 manifest |
| T4 | 更新 AU-08 文件级场景矩阵与 P1/P2 缺口分级 | done | P0=0；projection refresh 状态机登记 P1 |
| T5 | 复跑真实 Tauri / quality acceptance 与质量门禁 | done | 见 §5 |

## 5. 验证

- [x] 外部 verifier 单测：`pnpm --dir frontend test -- --run frontend/slice-verify/native-tauri-verifier.test.mjs`
- [x] 外部自动化驱动真实页面：`bash scripts/quality_accept.sh p1-chapter-adoption-reading --surface tauri`
- [x] 外部自动化驱动真实页面：`bash scripts/quality_accept.sh p1-chapter-edit-then-accept --surface tauri`
- [x] 外部自动化驱动真实页面：`bash scripts/quality_accept.sh p1-word-count-audit --surface tauri`
- [x] 外部自动化驱动真实页面：`bash scripts/quality_accept.sh p1-chapter-expansion-multichapter --surface tauri`
- [x] 外部自动化驱动真实页面：`bash scripts/quality_accept.sh p1-export-minimum --surface tauri`
- [x] 二轮外部自动化驱动真实页面：`bash scripts/quality_accept.sh p1-chapter-draft-generation --surface tauri`
- [x] 二轮外部自动化驱动真实页面：`bash scripts/quality_accept.sh au08-reading-readonly-no-write --surface tauri`
- [x] 二轮外部自动化驱动真实页面：`bash scripts/quality_accept.sh au08-reading-return-context --surface tauri`
- [x] 二轮 cross evidence：`bash scripts/quality_accept.sh au02-unadopted-candidate-no-reading-fact --surface tauri`
- [x] 二轮 cross evidence：`bash scripts/quality_accept.sh su02-artifact-projection-trace-isolation --surface tauri`
- [x] `bash scripts/quality_manifest_check.sh`
- [x] `bash scripts/task_done.sh --skip-static-scan --slice p1-chapter-draft-generation && node scripts/task_done_check.mjs`
- [x] `bash scripts/ai_static_scan.sh --top 10`（17 passed / 1 failed / 0 skipped；唯一 finding 为历史 gitleaks `accepted_risk`，0 touched-file finding，blocking=0，入口退出码 0）

## 6. 二轮缺口矩阵（2026-06-22）

二轮复核范围只处理第一轮已登记的剩余 P1/P2、external blocker 或 cross-reference，不回退 AU-08 的文件级可交付结论。本轮已关闭 3 个 AU-08 剩余缺口：`p1-chapter-draft-generation` cross-reference driver 漂移、`SC-AU08-D1` 阅读模式查看/导出/返回 no-write 专项验收，以及 `SC-AU08-B4` 返回工作台后继续同一 work/session 上下文专项验收。三处修复仅在外部 driver / verifier / quality manifest，生产 `frontend/src` 与 umbrella runtime 未改。AU-08 当前口径重算为 12/16 已验收、2/16 已实现未验收、2/16 部分实现。

| 场景 ID / 名称 | 第一轮状态 | 剩余缺口描述 | 缺口类型 | 优先级 | 当前证据 | 需要补的实现或验收 driver | 是否应在 AU-08 内关闭 | 建议 checkpoint / slice | 是否满足继续到 AU-09 |
|---|---|---|---|---|---|---|---|---|---|
| SC-AU08-A1 采纳章节后阅读模式看到真实目录 | 已验收 | 无 | 无 | - | `p1-chapter-adoption-reading` 二轮通过：12 章 TOC、总字数 135、`projection_refresh_status=STALE` | 保持 quality regression | 否 | keep regression | 是 |
| SC-AU08-A2 未采纳草稿不进入阅读模式 | 已验收 | 二轮发现 `p1-chapter-draft-generation` driver 文案等待漂移，真实 UI 已渲染 pending prose 卡但旧断言超时 | cross-reference / driver 漂移 | P1 | 修复后 `p1-chapter-draft-generation` 二轮通过：pending `prose_fragment` 未采纳、阅读模式检查前后未发送 adopt、TOC 12 章且无已采纳正文；`au02-unadopted-candidate-no-reading-fact` 二轮通过：空 TOC、候选文案不进阅读、no action/projection/write | 已补外部 driver：匹配当前作者可见文案，并等待新的 `channel.get_toc.done` | 是，已关闭 | `p1-chapter-draft-generation` harness drift | 是 |
| SC-AU08-A3 采纳正文后章节正文可读 | 已验收 | 无 | 无 | - | `p1-chapter-adoption-reading`、`p1-chapter-edit-then-accept` 二轮通过；编辑后采纳字数 40 | 保持 quality regression | 否 | keep regression | 是 |
| SC-AU08-A4 不把 mock 目录当真实作品 | 已验收 | 无 | 无 | - | `au02-unadopted-candidate-no-reading-fact` 二轮通过：`reading_toc_chapter_count=0`、`reading_total_word_count=0` | 保持空投影 regression | 否 | AU-02/AU-08 keep regression | 是 |
| SC-AU08-B1 点击目录切换章节 | 已验收 | 无 | 无 | - | `p1-chapter-expansion-multichapter` 二轮通过：第 1/2/3 章分别写入并从目录点击加载 | 保持多章导航 regression | 否 | keep regression | 是 |
| SC-AU08-B2 章节内容缺失时诚实显示 | 已验收 | 无 | 无 | - | `p1-chapter-expansion-multichapter` 二轮通过：未写章节显示 honest empty state | 保持空章 regression | 否 | keep regression | 是 |
| SC-AU08-B3 作品切换后阅读内容隔离 | 已验收 | 无 | 无 | - | `su02-artifact-projection-trace-isolation` 二轮通过：source/target `work_id` 不同，目标作品 TOC 4 次保持空，目标 trace/why 排除源作品 artifact/chapter | 保持 SU-02 cross regression | 否 | SU-02 artifact/projection/trace isolation | 是 |
| SC-AU08-B4 返回工作台不丢上下文 | 已实现未验收 | 第一轮缺“阅读返回后继续输入/同 work/session”专项真实页面断言 | 验收缺口 | P1 | `au08-reading-return-context` 二轮通过：真实工作台生成并采纳正文后进入阅读，点击“返回工作台”，继续发送 follow-up；summary 记录 `followup_turn_id=turn_19`，同一 `work_id=3b6f31bf-ad3e-4126-98d3-5e5aa9d198f6`、`session_id=c9553054-ce18-472f-9d07-3357d7930a0e`，且返回动作 no `author_action` / no `user_message` | 已补外部 driver/verifier 与 quality manifest；不改产品 runtime | 是，已关闭 B4 | `au08-reading-return-context` | 是 |
| SC-AU08-C1 已采纳内容变化后提示 stale | 已验收 | STALE banner 已有证据；完整 refresh job 不在本场景闭环 | 后续增强 | P1 | `p1-chapter-adoption-reading`、`p1-word-count-audit` 二轮均记录 `projection_refresh_status=STALE` | Projection job/status machine 后续补 | 否 | `au08-projection-refresh-no-write` / status machine | 是 |
| SC-AU08-C2 刷新投影不写入作品事实 | 部分实现 | 当前 refresh/retry 仍转普通聊天文本，不是专用 projection refresh action；缺 no-write driver | 设计偏差 / 验收缺口 | P1 | ADR-0016/VS-04 已冻结边界；暂无专用真实 driver | 新增专用 Channel/Application refresh action 或显式 no-op refresh，并证明 no production write | 否，需单独产品设计与 driver | `au08-projection-refresh-no-write` | 是，已登记后续 |
| SC-AU08-C3 重建中状态可见 | 已实现未验收 | UI banner 存在，缺真实 REBUILDING 状态来源 | 产品能力缺口 | P1 | runtime 派生测试；无真实状态 producer | Projection job/status machine 产生 REBUILDING 并补 Tauri driver | 否 | Projection job/status machine | 是，已登记后续 |
| SC-AU08-C4 重建失败可重试且不丢旧内容 | 已实现未验收 | UI banner/retry 存在，缺真实 FAILED 状态来源，retry 仍非专用 refresh action | 产品能力缺口 / 设计偏差 | P1 | runtime 派生测试；无真实 failure driver | Projection job/status machine 产生 FAILED，补保留旧内容/重试 no-write driver | 否 | Projection job/status machine | 是，已登记后续 |
| SC-AU08-D1 阅读模式不能编辑或采纳 | 已实现未验收 | 第一轮缺“阅读模式内无 author_action/write”专项断言；refresh 后续仍待专用化 | 验收缺口 | P1 | `au08-reading-readonly-no-write` 二轮通过：真实工作台生成并采纳正文后进入阅读，点击“导出全书”和“返回工作台”，期间 `author_action`、`user_message`、adoption、toolbox execution、production write claim 均为 0，返回后输入/发送可用 | 已补外部 driver/verifier 与 quality manifest；refresh 专用 no-write 另归 SC-AU08-C2 | 是，已关闭 D1 | `au08-reading-readonly-no-write` | 是 |
| SC-AU08-D2 无服务或 Channel 未就绪时诚实降级 | 部分实现 | 缺真实断网/Channel failure reading driver；失败态文案/空态区分仍可更清晰 | UX / 验收缺口 | P1 | runtime state 测试；真实 failure driver 无 | 与 AU-10 recovery 合并补 service disconnect / Channel failure reading driver | 否 | AU-10 recovery / AU-08 failure follow-up | 是，已登记后续 |
| SC-AU08-D3 阅读模式真实入口可被作者发现 | 已验收 | 无 | 无 | - | 本轮 8 个 AU-08/cross evidence 均从真实工作台可见入口进入阅读或读取投影 | 保持 regression | 否 | keep regression | 是 |
| SC-AU08-D4 阅读模式有自动化验收 | 已验收 | 二轮发现单个 cross driver 文案等待漂移；已修复并复跑。D1 no-write 与 B4 return-context 专项已补真实 Tauri driver | quality harness drift / 验收补强 | P1 | 本轮通过 `p1-chapter-adoption-reading`、`p1-chapter-edit-then-accept`、`p1-word-count-audit`、`p1-chapter-expansion-multichapter`、`p1-export-minimum`、`p1-chapter-draft-generation`、`au02-unadopted-candidate-no-reading-fact`、`su02-artifact-projection-trace-isolation`、`au08-reading-readonly-no-write`、`au08-reading-return-context` | 已补 `p1-chapter-draft-generation` 外部 driver、`au08-reading-readonly-no-write` 与 `au08-reading-return-context` 外部 driver/verifier；后续保持 nightly | 是，已关闭 | AU-08 quality regression | 是 |

二轮退出判断：AU-08 当前没有未关闭的本文件内 P0；本轮应关闭的 P1/cross-reference driver 漂移、D1 no-write 专项和 B4 return-context 专项均已关闭并复跑通过。剩余 P1 都需要新的 projection refresh/status 产品能力或异常降级 driver，不应以当前核心阅读链路证据冒充完整状态机闭环。满足进入 AU-09 的二轮退出标准。

## 7. 决策日志

- 2026-06-21 — 不再沿用 2026-05 “AU-08 0/16 完整验收”的旧口径。当前真实链路已经有 Channel/Application/Persistence Reading Projection；核心阅读主链以 P1 chapter drivers 为当前 evidence source。
- 2026-06-21 — Projection refresh job/status machine 仍未闭环：专用 refresh action、REBUILDING/FAILED 真实来源、refresh no-write driver 登记为 AU-08 P1，不把普通聊天文本 refresh 伪装为已完成的 projection refresh。
- 2026-06-21 — 本 checkpoint 只补外部 harness/quality/docs/tasks，不改产品代码，因此没有新增产品验收感知逻辑。
- 2026-06-21 — `scripts/tauri_slice_verify.sh` 的 `sync_tauri_conf` 改为幂等覆盖，避免目标内容不变时仅因重写 `tauri.conf.json` 触发 Tauri watcher 重建；这是验收 harness 稳定性修复，不改变产品 runtime。
- 2026-06-22 — 二轮复核发现 `p1-chapter-draft-generation` 旧 driver 仍等待“待确认的创作材料”文案，当前真实 UI 已是“待保存章节草稿/章节正文草稿”。修复只在外部 driver：点击可见“阅读”按钮后等待新的 `channel.get_toc.done`，并继续断言未采纳 prose 不进阅读。生产 runtime 未改。
- 2026-06-22 — 二轮补 `au08-reading-readonly-no-write` 关闭 `SC-AU08-D1` no-write 专项。外部 Tauri driver 从真实工作台生成/采纳正文后进入阅读模式，点击真实导出和返回，verifier 只消费 UI frames / app JSONL / `slice_verify.ui_state.done` 证据，断言无 `author_action`、无 `user_message`、无 adoption、无 tool dispatch、无 production write claim，且返回工作台后输入/发送恢复可用。生产 runtime 未改，refresh 专用 no-write 仍归 C2 后续。
- 2026-06-22 — 二轮补 `au08-reading-return-context` 关闭 `SC-AU08-B4` 返回上下文专项。外部 Tauri driver 从真实工作台生成/采纳正文后进入阅读模式，点击真实返回，再发送 follow-up，verifier 断言返回动作本身无 `author_action` / `user_message`，follow-up 的 websocket `channel.user_message.start/done` 与 `turn_result` 保持同一 `work_id` / `session_id`。生产 runtime 未改。

## 8. 试行反馈

- AU-08 历史 evidence `au08-adoption-reading-projection` 仍可作为背景，但当前可复跑入口应优先使用 `p1-chapter-adoption-reading`、`p1-chapter-edit-then-accept`、`p1-chapter-expansion-multichapter` 等 `tauri_slice_verify.sh --list` 中的 slice。
- Reading Projection 的“当前可读”与“异步 projection refresh job/status machine”应分开验收；前者是 AU-08 文件级核心，后者是后续 P1 能力。

## 阅读投影状态与失败恢复补验

- 状态：**blocked（2026-10-31 CP0 done；CP1 真实页面故障/重试矩阵需要外部可注入的 channel/投影读取失败入口，当前 harness 只有消息投递故障代理，缺口未就绪）**。
- 来源：[AU-08](../../docs/design/acceptance/author/AU-08-reading-mode.md)、[全量对账 A05/D13/F17](../2026-10-27-design-to-execution-reconciliation.md)。`ReadingMode.tsx` 已有 FRESH/STALE/REBUILDING/FAILED 与重试消费，旧文档“没有真实 producer”需按现链核对；本项不默认重建 projection job。
- 下一步：对账 B28 R4、现有 manifest、投影读取与刷新错误链，冻结状态来自何处、失败期间旧内容如何展示、何时允许重试及转回 FRESH；补缺失的失败/整组失败/重建中/恢复与 no-write 矩阵。
- 完整后果：采纳后过期提示与实际版本一致，重建中/失败诚实可见，旧内容不得伪装为最新，重试成功后消费同一作品的已采纳正文；离线、跨作品切换、重复刷新及刷新中失败均无权威正文或采纳状态变更。不能把用户发一句“刷新”或直接调用后端当页面证明。
- 边界与证明：复用 ReadingMode、TanStack Query、现有投影读取和刷新入口；先做局部状态/失败反例，再由外部真实 Tauri 驱动阅读、故障、重试和恢复，核对网络/状态/持久事实。若发现缺少真实能力再按本原范围最小修复，产品验收感知 no；不是重做 B28 修订或 B46 待办箱。


### CP0 对账（2026-10-31）

- `ReadingMode` 四态来源：
  - FAILED = `projection.isError`（含连接/读取失败）；即使有旧 data 也显示失败，不冒充 ready；
  - REBUILDING = `isFetching`（手动/自动 refetch）；
  - STALE = `isStale && data`（缓存被 invalidate 后的旧内容，明确 banner）；
  - FRESH = 有 data 且非以上状态；无 data 时 null。
- `readingProjectionQuery`：`staleTime: Infinity`、`refetchOnMount: always`、`refetchOnWindowFocus: false`、`retry: false`；查询只读 `getToc` + `getChapterContent`，无写入路径。
- 状态派生 `deriveReadingProjectionState`：error/FAILED→failed；非数组→unknown；空→empty；STALE/REBUILDING→stale；其余→ready。CP1 已补单测覆盖 stale/rebuilding/failed 优先于旧章节。
- **真实缺口**：
  1. 四态是客户端缓存语义，不是服务端权威 projection version/revision；离线/跨进程无版本比较，无法证明“过期提示与实际版本一致”；
  2. 没有可外部注入的失败/部分失败/重试夹具入口；`retry=false` 下 FAILED 后只能手动 refetch；
  3. 旧内容在 STALE/REBUILDING 展示有 banner，但失败期间旧内容是否展示由 `hasContent`（仅 ready/stale）决定；需真实页面证明失败不伪装最新。
- CP1 计划：外部真实 Tauri 驱动阅读、断连/读取失败、手动重试、恢复与跨作品切换；记录网络/状态/持久事实，证明无权威正文/采纳状态变更；若需服务端版本能力，先登记设计缺口，不在本项预建 projection job。

### CP1 阻塞记录（2026-10-31）

- CP1 要求外部真实 Tauri 驱动阅读→读取失败→重试→恢复/跨作品切换，并证明无权威正文/采纳状态变更。真实失败需要让 `get_toc`/`get_chapter_content` channel 调用失败；当前外部 harness：
  - 只有 `q3d-message-delivery-recovery` 的消息投递故障代理（对 Websocket delivery 注入），没有可按 slice 注入 `get_toc`/`get_chapter_content` 响应失败/超时的通用代理；
  - `page.context().setOffline(true)` 会让整个 socket/服务断开，无法稳定区分“投影读取失败 vs 连接断开 vs 重连恢复”，且可能误触其它语义；
  - 直接停后端/改 DB 会伪造状态，不能作为产品闭环证据。
- 按“不无界等待/不伪造故障”原则停止，登记 harness 能力缺口：需要通用按 channel 请求注入错误/延迟并保留可观测恢复（B37/AU10 类）。解除后补失败/REBUILDING/STALE/重试/跨作品矩阵。
- 未改产品逻辑；不把 CP0 单测当 CP1 真实页面证据。

## 可独立推进 channel 故障注入代理（2026-10-31）

- 状态：todo（作者 2026-11-13 选 A：批准新 scoped 预注册/预算，只重放 parent_ref 修复后的单链；代理自检 done；两批原生预算耗尽的历史证据只读保留；待真实 Tauri 页面执行）
- 范围：通用按 channel（get_toc/get_chapter_content）注入错误/延迟的外部代理，复用既有 `native_question_transport_proxy.mjs`；不改产品代码、不增验收开关。
- 冻结契约：`transport-control.json.channel_faults[event] = {mode, count, delay_ms?}`；event 仅允许 `get_toc` / `get_chapter_content`，mode 仅 `error` / `delay`，count 1–10，delay 0–30000ms。按 Phoenix ref 精确消费；error 返回同 ref/topic 的 `phx_reply(status=error, reason=external_channel_fault)` 且不到上游；delay 后真实转发；次数耗尽自动恢复，全部动作写 `native-transport.jsonl`。
- 代理证据：`node --test scripts/native_question_transport_proxy.test.mjs` = 7/7，覆盖规则消费/递减/数值边界/非法输入、同 ref error、真实 WS error 零上游后恢复、真实 WS delay 后恢复。`node scripts/next_task_check.mjs` 通过；静态扫描 17 PASS / 2 FAIL / 1 SKIP、0 touched-file findings，唯一 blocking 仍是未闭环任务的过期 task-done manifest。
- ub-mode 质量门：新增 `consumeChannelFault` / `channelErrorReply` mutation 分别 24/24、2/2（均 100%）；整文件 40/71 = 56.3%，其余 31 个幸存变异位于既有 B26 HTTP/断线/改绑分支，因此 mutation 总门仍红，不声称通过。crapper 仅无覆盖率复杂度清单，不声称 CRAP 通过。
- 下一步：真实 ReadingMode 页面中注入 `get_chapter_content` error，证明 FAILED 可见且旧内容不冒充最新；恢复后手动重试读到同一作品已采纳正文，并核对 no-write。完成后回推 AU08 CP1 与 P1-AUDIT-BC 依赖；legacy proxy 变异回归另行补齐，不用新增 helper 的 100% 代替整文件质量门。
- 原生页面预注册：`artifacts/model-contracts/au08-channel-fault/preregistration.json`（批次 ≤2、单批 ≤600s、slice_verify、失败只读）；场景 `au08-reading-projection-failure-recovery` 的 driver/evidence/batch/registry 已接线，AX 三态、同 ref error/恢复帧与采纳前后 DB 快照为必需证据。`quality_manifest_check.sh` 当前被本机缺少 PyYAML 阻断，未改用非标准解析或自行全局安装。

### 原生批次预算耗尽（2026-10-31）

- `au08-cp1-01`：prepare 将 `seedFields` 返回的字段函数误当对象，SQLite 绑定 `undefined`；未启动窗口/产品操作。修正后在失败证据临时副本重放 prepare 通过，原目录未改。
- `au08-cp1-02`：`source_pending` 120s timeout，无 summary。只读 wire 证明确定性 provider 实际已生成 `prose_fragment`（turn `message_...:agent:5`），根因是 driver 只匹配父消息 `turn_id`，未接受合法的 `agent_run.parent_turn_ref`；不是产品无候选。已抽 `turnMatchesMessage` 并新增 `native_au08_projection_evidence.test.mjs` 回归，但**未再跑页面**。
- 两批达到预注册上限，停止第三批；STALE→error→FAILED→重试→FRESH 全链没有原生 summary，不能标 done，也不能回推 AU08 CP1/P1-AUDIT-BC 已解除。
- 局部证据：代理测试 7/7 + parent_ref 回归 1/1，JS/bash 语法与 `git diff --check` 通过。`quality_manifest_check` 仍缺 PyYAML；mutation 总门 56.3% 与 legacy survivors 未闭环。
- 恢复选项：A（推荐）作者批准新的 scoped 预注册/预算，只重放 parent_ref 修复后的单链，不整批刷分；B 暂缓原生页面，保留代理自检与 blocked 状态并推进其他候选。未选择前不再启动 AU08 原生批次。

### 2026-11-13 作者选 A：scoped 单链补验

- **决策**：作者选择 A——新 scoped 预注册/预算，只重放 `parent_ref` 修复后的单链，不整批刷分。
- **预注册**：`artifacts/model-contracts/au08-channel-fault/preregistration-scoped-single-chain-20261113.json`（status=preregistered；1 批/0 重试；证据目录 `artifacts/slice-verify/au08-reading-projection-failure-recovery-tauri-native-scoped-20261113/`；supersedes `au08-channel-fault-native-cp1-20261031`）。
- **修复前提**：`turnMatchesMessage` 已接受 `agent_run.parent_turn_ref`，回归 `native_au08_projection_evidence.test.mjs` 1/1。
- **验收判据**：沿用原 criteria（STALE→error→FAILED→重试→FRESH、同 ref channel error、旧内容不冒充最新、no-write、DB 快照一致）。
- **边界**：只验单链；两次失败批次的完整根因矩阵不代签；legacy B26 proxy mutation survivors 不在本批。
- **下一步**：真实 Tauri 页面执行 1 批；失败只读保留，不重跑换分；完成后回推 AU08 CP1 与 P1-AUDIT-BC 依赖。

# ADR-0039 作品概览的作者直接编辑

- 状态 **Accepted**，2026-12-13。依据作者确认的概览分区与直接编辑方向、[VS-04 作者直接管理作品资产](../contracts/VS-04-adoption-boundary-contract-pack.md#作者直接管理作品资产2026-12-11) 与 [07 §4.1](../07-workbench-ui-contract.md#41-决策面注册表)。
- 首个切面为 [B101 §2.4](../../../tasks/slices/B101-author-direct-work-asset-editing.md#24-作品概览的作者操作2026-12-13-确认方向)。对应 [00c §7 和 §8.2](../00c-state-and-contract-atlas.md#82-batch-b状态行为与写入边界) 的作者授权、来源与写入责任。保留 ADR-0010 的候选采纳边界和 ADR-0037 的单主 Agent 体系，不恢复旧注册表和代码生成。

## 背景

《雾渡》已有六章，但概况只有书名。作者在原概览看不到还能补哪些信息。作品最后打开时间会随浏览改变，已有作品状态则用于采纳及归档。二者都不能直接表达创作进展。

## 决策范围

仅确定作者查看和保存本书基本资料、创作计划及方向的权限，核对与旧提案的关系。详细呈现归 [UI43 §4.1](../ui/43-structure-panel.md#41-l1-概览-overview)。

## 非目标

不推断文风、创作状态或完结时间，不生成封面，不自动改稿。人物、正文、规则编辑及独立创意的取舍沿各自操作，不共用任意对象写入接口。

## 考虑过的方案

- 每项都交给模型提案可以复用现有候选。作者只是填一个署名或目标也要等待生成和再次采纳。
- 独立保存一份界面资料能快速显示，但会令正式档案、模型与作者面对不同版本。
- 复用作品本身和作者动作事务。界面单独保留编辑草稿，明确保存后所有入口读取同一份事实。本轮采用此方案。

## 最终决策

1. 只有活跃会话的服务端操作可提交。按作品、会话、动作、所见版本与提交身份核对。作者保存实际差异，可清空可选项，书名保持必填。保存及来源回执在同一短事务完成。同一次重试恢复原回执，不覆盖后续改动。
2. 署名、创作状态、封面由作者管理。创作状态独立于采纳状态。封面经系统选取，从当前作品按需读取。原件不进入模型请求、操作回执或其他作品。
3. 题材、简介、标签、整体文风、基调、全书计划和创作方向纳入正式作品概况。模型仅能按需查阅或提交待采纳方案。直接编辑无需模型，使用原有正式材料版本使变更前的依据失效。纯管理资料不影响旧文学提案资格。
4. 进度按实际正文与结构统计。最近创作取作者输入和已提交的作者操作，忽略仅打开作品的动作。讨论入口只准备可编辑的输入，已有草稿时不覆盖。

## 决策理由

作者能明确给出一个值并点击保存时，应用有足够的授权和确定性。需要协调大纲、既有章节和人物动机时仍由作者主动发起讨论。两条路径可以核对同一份资料和作品版本。

## Contract 影响

S11 沿工作台 Channel。通过 `get_work_profile` 交付概况、版本和 `available_actions`，封面只在有值时调用 `get_work_cover`。通过 `author_action` 提交 `edit_work_profile`、实际字段差异与提交号。成功返回 `profile_saved`，旧版冲突保留输入。新资料沿 `read_archive(profile)` 和 `propose_work_profile/v3` 供现有创作链使用。

## Umbrella 边界影响

领域核对字段、封面内容、版本和回执身份。持久层负责按作品保存、事务与来源记录。应用按会话读取并交付操作，Web 只做范围和传输。前端用现有 Query 管理正式资料及刷新，Rust 只负责本地选图。没有新增应用依赖、模型运行时或后台作业。

## UI / Trace / Replay 影响

服务端保存修改前后字段及版本，封面只留摘要值。重放不再次修改作品。界面可按分区核对新值与冲突，不能把助手回复投影为已保存。历史会话只读。

## 垂直切面证明

先核只有书名时的填写入口，再核保存和取消、旧方案资格、新会话查证、清空与实际重开。直接产品测试另核旧窗口、重试、跨作品和无效输入。结果见 [B101 桌面证明](../../../tasks/slices/B101-author-direct-work-asset-editing.md#分区保存与重开)。

## 迁移与兼容

[现有 works 表的增量迁移](../../../apps/novel_persistence/priv/repo/migrations/20261213000001_expand_work_profile.exs)仅新增六个可空字段。既有资料不回填，新增空文学字段不使旧提案失效。旧书无需先补资料。不得以回退代码为由删除作者新录入的值。

## enforced_by

[WorkProfile](../../../apps/novel_domain/lib/novel_domain/work_profile.ex)、[WorkProfileEdit](../../../apps/novel_domain/lib/novel_domain/work_profile_edit.ex)、[WorkRepo](../../../apps/novel_persistence/lib/novel_persistence/work_repo.ex)、[直接产品测试](../../../apps/novel_application/test/novel_application/work_profile_edit_test.exs)、[作品概览](../../../frontend/src/components/archive/WorkOverview.tsx)及 [ProfileDraft](../../../frontend/src/lib/workProfile.ts)。

## enforcement_gaps

本机验证不代签其他系统。冲突和重试以直接测试证明，未用两个同时打开的真实窗口验收。模型自由回答中的内部标识仍需独立评估。

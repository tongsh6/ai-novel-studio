# B99 · 人物关系与势力态势

**状态**：**todo（CP0 设计）**。作者检查长篇中的师徒、盟友或阵营变化时，需要能直接看到关系、依据和关键转折。人物清单或对 37 项创作要素的一次审计不能交付这种操作。Issue #2 明确了人物图、势力图、势力变动时间线及作者纠正关系的目标。[原始需求](https://github.com/tongsh6/ai-novel-studio/issues/2) · [人物与连续性领域模型](../../docs/design/domain/22-continuity-model.md)

**按当前架构设计。** 从同一部作品中两个有稳定身份的人物、一处写明关系的已采纳段落开始。在 [WorkArchiveRepo](../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex) 与 [档案抽屉](../../frontend/src/components/archive/ArchiveDrawer.tsx) 的边界核对人物、关系及来源可用到什么程度。AI 对原文的提炼由单主 Agent 按需读取并提交候选。作者明确采纳或纠正后才更新作品关系，视图按作品读取已确认结果。只有找出现有作品事实无法表达的关系或势力变更后，才设计最小身份和持久关联。

**验收和边界。** 作者由两个节点读到关系、类型及出处，通过作者动作纠正关系，刷新与重开后仍准确，未采纳推断和其他作品的人物不混入。含势力的题材再核结盟、反目等关键事件的顺序，无势力题材不展示空图。目标是当前关系快照和关键事件，不逐章复制整张图。CP0 保留图形展示的明确需求，由真实关系样稿确定首个交付范围和布局。当前仅登记设计。

<a id="relationship-delivery"></a>

## 双方共享的关系及单次转折（2026-12-27）

**四层落实与验收**　同一对人物既是师徒又是盟友。对照从未结盟和后来解盟。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 主创区分关系事实、单方看法与阶段转折。 | 修正误记不制造历史转折，解盟不自动解除师徒名分。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | [09D](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-relationships) 双向查，[10C-1](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-new-relationship) 新建，[10C-2](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-relationship-correction) 纠错，[10C-3](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#propose-relationship-change) 演变。 | 从双方进入可定位同一关系，三个入口各只处理自己负责的变化。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 给双方身份、角色、时期、原文或作者决定及已选版本。 | 换查对方时角色方向正确，回写旧章保留当时立场。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-identity-and-version-checks.md#objects) | 按双方身份、原版与授权核同一变化，保留独立关系和出处。 | 不生成互相矛盾的两条记录。只拟稿或舍弃不改正式关系。 |

**[实窗验收](../../docs/engineering/scenario-acceptance.md)**　从两个人物分别查关系、纠错、再验后续转折和重开。对照下一场称呼与行为，图形和势力视图仍按原阶段独立验证。

**todo，承接 [37 关系模型](../../docs/design/domain/37-character-relationships.md)、[09D](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#read-character-relationships) 和 [10C-1、10C-2、10C-3](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#relationship-proposal-instructions)。** 依赖本书双方可靠身份和可核的原文或作者决定。[25 项落地范围](#relationship-scope)已定稿。先用同一对师徒兼盟友核现有资料能否各自定位名分、角色、关键阶段和来源。补齐双方同源查阅、原件与手改、独立转折定位、合法作者处置和正式读回，再按真实资格逐项开放关系稿。没有精确目标时不扩大到整层关系。

从双方各查一次，分别验新增盟约、只撤下误记的解盟、真实解盟和假装决裂。重开后旧阶段、独立师徒名分与未了责任仍可查。作者图形视图、势力变化与纠正的原有要求不因工具可调用而关闭。

<a id="relationship-scope"></a>

## 人物关系资料按创作场景落地（2026-12-27）

**作者已确认[25 项落地范围](../../docs/design/domain/37-character-relationships.md#relationship-implementation-scope)，实施 todo。** 沿用 09D、10C-1 至 10C-3 的工具指令。以 `7c134858` 的[场景与源码对照](../../docs/design/notes/2026-12-27-character-relationships-scope.md#relationship-baseline)作为起点。先核身份、各层关系、双方角色与来源在正式读写、图形视图和主创使用中是否一致。保留公开说法、范围和例外。只有发生阶段变化或需要单独纠正时才核定转折的独立定位。

1. **先对照来源。** 沿 [G2 人物身份](VS-00G-fact-inventory-run.md#character-profile-scope)、[G3 人物经历](VS-00G-fact-inventory-run.md#experience-implementation-scope)与有效决定，从两个人各自出发，能否找回同一份有依据的名分、角色方向和出处。用[第 53 章称呼与授艺](VS00D-G-GAP-RECONCILIATION.md#L4484)核不能由叫法认亲或由授艺认定正式师承。所指不清时先保留线索。
2. **核真正缺少的操作。** 同一对人物既是师徒又是护送盟友，另外欠款。依次在独立场景中确认新增一层、只改错项、只撤下误记的解盟、真正从交清货物起解盟、假装决裂。能从任一方区分目标、前后阶段和实际效力。不能因缺少单次转折目标就撤整层。保留借款、其他名分、原句和未改阶段。图形视图与底层读口沿同一事实和出处。
3. **核后续创作是否改善。** 沿[第 71 章托付](VS00D-G-GAP-RECONCILIATION.md#L4611)与[第 72 章回改](VS00D-G-GAP-RECONCILIATION.md#L4616)，区分母子身份、短期照看、实际住处和孩子的感受。时点状态、所知与修订依据分别联动 [B54](B54-continuity-time-and-state.md#character-state-delivery)、[B64](B64-coordinate-aware-memory-consumption.md#knowledge-window-delivery)、[B67](B67-revision-aware-ledger-maintenance.md#knowledge-revision-delivery)。有据的原文可直接用于下一稿，不能为写这场戏强制创建成对关系。
4. **正式验收。** 在真实桌面核作者输入、关系与势力视图、原件与手改、实际交付、授权和效果回执、重开和同书新会话后继请求及实际成稿。对同名异书、旧稿失效、撤证仍有独立出处分别保留反例。模型能解释关系不能替代正式关系可查改，资料读对也不能代签成稿。

# 44 Reading Mode

> 状态：草案
>
> 角色：定义与创作环境分离的纯净阅读体验模式。

---

## 1. 语义来源

本文所定义的阅读模式原则投影自：

- `../domain/27-reading-projection.md`：阅读投影的生成规则。
- `../contracts/VS-04-adoption-boundary-contract-pack.md`：accepted source、candidate selection 与 adoption/projection 边界。
- `../adr/ADR-0016-projection-hint-ui-v3.md`：ProjectionHint 与投影刷新提示。
- `../07-workbench-ui-contract.md` §7 / §8：projection hint refresh only，不授权 UI 写入。

---

## 2. 不负责范围

- 不参与 Authoritative 状态的修改。
- 不负责暂态草稿（Tentative Artifact）的常规展示。
- 不定义具体字体排版与段落间距等视觉细节。

---

## 3. 核心原则：阅读独立于创作

Reading Mode 必须是一个干净的“成品”消费面，给作者提供如读者般的审视视角。
- **分离入口**：从 Workbench（工作台）的主菜单或目录树进入，全屏或大区域展示。
- **章节定位**：目录与正文标题使用当前章序区分同名章节。章节重排后，两个位置同步显示新章序。
- **消费对象严格限制**：默认**只消费** `accepted` 的投影结果。即：
  - `reading_projection_root`
  - `reading_projection_toc`
  - `reading_projection_chapter`
  - `reader_recap`

默认**不消费**（并且严禁混入）：
- Tentative artifact (暂态稿件)
- Debug trace
- Provider raw output
- 未采纳的 Maintenance artifact
- 未采纳的 Experience artifact

**B93 现役阅读投影**：从当前 slot 目录获得真实章节与位置标签，从真实 scene_id/draft_id 读取已采纳正文。空位置不伪造章节，未写章仍按实际身份显示；以服务端 has_prose 区分未写与已有正文（不是按字数判定）。前端 wire 由 schemas.ts 统一验证，缺失事实不补造零值。已退役 P1 阅读页审计无现役生产者，其旧 UI 分支与专属测试移除；不替代实际作品统计或独立创作审读责任。作者确定性结构纠错从档案进行，阅读面继续只读。

**2026-12-11 成品阅读裁决**：遵循 [27 §9](../domain/27-reading-projection.md#9-reading_projection_chapter)，场名称/场级规划是创作信息，不是默认成品标题。阅读正文只消费服务端已拼合的章 `content` 和章 `has_prose`；标题沿真实目录的章位置，卷章目录保留。不得重新遍历各场插入标题、空场提示、内部标识或自行拼合分隔符；实际作者写在正文里的小标题及文本原样保留，不凭文字或标题猜测。`ProseText.join` 是唯一场间拼合规则，与导出同源；既有段落呈现保持，不新建开关。未写章显示章级空态，真实场名和场位置仍在创作档案及领域读口，不删对象或原文。旧验收曾要求显示有效场标题，此项现役裁决覆盖该展示义务，不改写历史验收证据。

---

## 4. Projection Status 的显式表达

由于阅读模式本质是展示底层数据的“投影 (Projection)”，该投影可能因底层数据被修改而失准。UI 必须明确展示当前阅读内容的投影状态（四态）：

1. **`FRESH`（最新）**：当前展示的内容与底层权威状态完全一致。UI 可不加干扰正常显示。
2. **`STALE`（过期）**：底层数据已有变更，但当前投影尚未重新生成。
   - **UI 必须**：保留阅读界面（过期不代表崩溃，内容依然可读），但需在醒目位置（如顶部 Banner 或浮层）提示作者“内容已不是最新”，并提供“刷新投影”或“进入更新流”的入口。
3. **`REBUILDING`（重建中）**：后台正在重新生成新的投影。
   - **UI 必须**：显示正在生成的 Loading/Progress 状态，可保留原 STALE 内容供阅读，或置灰展示。
4. **`FAILED`（失败）**：投影生成发生致命错误。
   - **UI 必须**：展示错误提示及重试（Retry）按钮，此时无法提供有效的阅读内容。

---

**从人物页回到原文。** 以 [ADR-0040](../adr/ADR-0040-character-passages-and-drafts.md) 的真实章节身份、当前正文字样、序号和来源指纹定位高亮。人物经历定位其实际完整原段，不以姓名作为定位词；普通姓名搜索仍按姓名命中。原文变化后撤下定位并提示查回新版。返回工作台保留原输入、检索词与所选处。高亮不进入存储或导出。

## 5. Tentative Preview 的隔离

在极少数场景下，作者可能需要“预览”尚未采纳的草稿在阅读器里的效果。
- 必须设立显式的预览通道（Preview Path）。
- 例如以 `[预览模式：未保存的修改]` 的明确标识出现。
- 绝不允许将 Tentative 内容默认混入正规的 Reading Mode。如果当前暂无 Contract 支持安全预览，该功能在 UI 阶段直接标为 Deferred，不得用假数据绘制完整交互闭环。

---

## 6. 对应原型与验收标准约束

对应核心骨架原型：`novel-studio.pen → 44§3-reading-mode (hEGz0)`（`1280×800` 暖纸规范：`52px` 顶栏、非 `FRESH` 投影状态横幅、左侧 `272px` 目录侧栏、右侧 `700px` 正式正文阅读画布）。

1. 必须默认只消费 accepted / authoritative source。
2. 必须明确使用并展现阅读投影规定的 `FRESH` / `STALE` / `REBUILDING` / `FAILED` 四个状态。
3. 必须合理解释 STALE（旧投影可读，但需提示）。
4. Tentative preview 若有必须显式分离，如无 contract 来源不画交互。

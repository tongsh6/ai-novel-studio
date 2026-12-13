# Domain — 小说领域模型索引

> 小说领域对象、连续性、风格、上下文组装、阅读投影、创作生命周期、质量经验等领域设计。消费者：application / domain / frontend。
>
> 编号沿用历史 20–34 序列（合并前的领域模型主干），与顶层 v3 主链 `00–08` 是不同维度，不要混淆编号。当前主链的小说要素全景见 `../08-novel-element-model.md`（domain 各文档的 v3 上游）。

## 文档

| 文件 | 内容 |
|---|---|
| `20-novel-domain-overview.md` | 领域总览 |
| `21-novel-object-model.md` | 对象模型（主结构/资产/连续性/风格四组） |
| `22-continuity-model.md` | 连续性模型（state_snapshot/timeline_event/foreshadowing/worldrule/chapter_summary） |
| `23-style-and-author-intent.md` | 风格与作者意志（style_sample/writing_preferences/brief/feedback_patch） |
| `24-novel-intent-catalog.md` | 小说层意图目录 |
| [25-maintenance-hooks.md](25-maintenance-hooks.md#作品变化任务队列) | 作品变化任务队列、提交后唤醒、按需分析与恢复的设计 |
| `26-context-assembly-policy.md` | 上下文组装策略（消费者分型、组装顺序、降级路径） |
| `27-reading-projection.md` | 阅读投影对象族 |
| `28-authoring-lifecycle.md` | 创作生命周期 |
| `33-experience-engine.md` | 经验引擎（experience rule/evidence/artifact）；执行承接见 [B68](../../../tasks/slices/B68-experience-rule-governance.md) |
| `34-novel-element-field-priority.md` | 小说要素字段优先级 |

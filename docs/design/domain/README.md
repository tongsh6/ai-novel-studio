# Domain — 小说领域模型索引

> 小说领域对象、连续性、风格、上下文组装、阅读投影、创作生命周期、质量经验等领域设计。消费者：application / domain / frontend。
>
> 领域文档从 20 起编号，35–40 分别细化人物长期资料、经历、关系、动态状态、认知与信息差、成长与弧光。41 细化世界观与世界规则。顶层主链使用 `00–08`，小说要素全景见[小说要素模型](../08-novel-element-model.md)。 领域模型 35–41 的任务分工与验收入口见[实施去向](../../../tasks/2026-10-27-design-to-execution-reconciliation.md#authoring-design-delivery)。

## 文档

| 文件 | 内容 |
|---|---|
| `20-novel-domain-overview.md` | 领域总览 |
| `21-novel-object-model.md` | 对象模型（主结构/资产/连续性/风格四组） |
| [22-continuity-model.md](22-continuity-model.md) | 连续性、时点、状态、世界规则与伏笔。[关键剧情事实 26 项落地范围与维护原则](22-continuity-model.md#plot-implementation-scope)和[伏笔与悬念 30 项落地范围与维护原则](22-continuity-model.md#foreshadowing-implementation-scope)均按方案 C 定稿。[时间线贯穿全书](22-continuity-model.md#timeline-foundation)，支撑故事发展与叙事创作。[50 项资料落地范围与维护原则](22-continuity-model.md#timeline-implementation-scope)已整体定稿 |
| [23-style-and-author-intent.md](23-style-and-author-intent.md) | 风格样本、长期偏好、局部委托和反馈。[写作风格与创作约束 35 项落地范围与维护原则](23-style-and-author-intent.md#writing-implementation-scope)按方案 C 定稿 |
| `24-novel-intent-catalog.md` | 小说层意图目录 |
| [25-maintenance-hooks.md](25-maintenance-hooks.md#hook-lifecycle) | 创作全程的 Hook、[首期执行器注册与调度定稿](25-maintenance-hooks.md#hook-refactor)、[现有作品变化队列](25-maintenance-hooks.md#作品变化任务队列)与世界规则分项 |
| `26-context-assembly-policy.md` | 上下文组装策略（消费者分型、组装顺序、降级路径） |
| `27-reading-projection.md` | 阅读投影对象族 |
| `28-authoring-lifecycle.md` | 创作生命周期 |
| `33-experience-engine.md` | 经验引擎（experience rule/evidence/artifact）；执行承接见 [B68](../../../tasks/slices/B68-experience-rule-governance.md) |
| `34-novel-element-field-priority.md` | 小说要素字段优先级 |
| [35-character-profile.md](35-character-profile.md) | 人物长期资料及[30 项落地范围](35-character-profile.md#profile-implementation-scope)定稿，另含综合小传与两项规划的关联和修订分工 |
| [36-character-experiences.md](36-character-experiences.md) | 共同事件与各自经历、22 项资料和[实际落地范围](36-character-experiences.md#experience-implementation-scope)定稿，含来源与修订分工 |
| [37-character-relationships.md](37-character-relationships.md) | 12 类关系与[25 项落地范围](37-character-relationships.md#relationship-implementation-scope)定稿，含各方视角、并存名分、阶段转折与修订分工 |
| [38-character-dynamic-state.md](38-character-dynamic-state.md) | 人物动态状态及[27 项落地范围与维护原则](38-character-dynamic-state.md#state-implementation-scope)定稿，含时点判断、场景衔接与修订分工 |
| [39-character-knowledge-and-information-gaps.md](39-character-knowledge-and-information-gaps.md) | 人物认知与信息差及[25 项落地范围与维护原则](39-character-knowledge-and-information-gaps.md#knowledge-implementation-scope)定稿，含信息传播、叙述视角与揭示边界 |
| [40-character-growth-and-arcs.md](40-character-growth-and-arcs.md) | 人物成长与人物弧光及[26 项落地范围与维护原则](40-character-growth-and-arcs.md#growth-implementation-scope)定稿，含变化依据、修订分工和阶段审读 |
| [41-worldbuilding-and-world-rules.md](41-worldbuilding-and-world-rules.md) | 世界观与世界规则及[38 项落地范围与维护原则](41-worldbuilding-and-world-rules.md#world-implementation-scope)定稿，含适用范围、条文与分项效力、修订分工和创作示例 |

# 45 Guided Conversation Flows

> 状态：草案
>
> 角色：定义基于 Intent 系统的引导式对话流程。

---

## 1. 语义来源

本文提及的引导流和槽位约束来源于：

- `../domain/24-novel-intent-catalog.md`：小说领域的意图目录。
- `../domain/28-authoring-lifecycle.md`：创作周期的阶段划分。
- `../03-capability-toolbox-contract.md`：slot draft、capability gate 与工具能力边界。
- `../05-turn-behavior-and-state-model.md`：blocking slot 才打开 clarification，confirmation / correction / cancellation 的行为边界。
- `../07-workbench-ui-contract.md` §4-§8：clarification / confirmation / candidate action 的 UI 消费方式。
- `../quality/32-human-approval-policy.md`：人工确认策略要求。

---

## 2. 不负责范围

- 不自造新意图，所有流程必须从 `../domain/24-novel-intent-catalog.md` 中寻找对应。
- 不自造意图所需的信息字段，必须依赖 capability / slot contract 提供的字段。

---

## 3. 引导流程设计心智

引导流（Guided Flows）描述作者真实创作需求及可能的交互结果，不是可执行的固定流程图。按 [愿景 §2.1–2.4](../00-vision-and-engineering-roadmap.md)、[07 §2.5](../07-workbench-ui-contract.md#25-统一主-agent-产品交互2026-12-02作者确认-u3) 和 VS-00M §2.1，同一主 Agent 自主理解意图、按需求证、讨论、规划、生成候选、复核、调整或询问作者；应用在真实执行边界校验所需参数、权限、来源、风险与预算。

**核心机制（U3 作者确认，2026-12-02）：** 先表达目标，再由主 Agent 依据实际上下文选择行动；只有真实缺失且不能通过合法求证解决的信息才询问作者，只有实际权限/风险要求时才确认。以下场景为作者价值、业务前提和可能结果的示例，不是每次请求必须经历的阶段、固定槽位顺序、角色路由或强制确认模板。已有完整事实、明确的作者授权与低风险候选请求可以直接处理；权威写入及高风险效果仍遵循真实门禁/采纳。


### 3.1 必填 slot 不是作者表单

`required_to_execute` 表示系统执行前必须获得稳定参数，不表示作者必须一开始就知道答案，更不表示 UI 应把流程设计成表单填写。

Guided Flow 的默认原则是：

1. 作者可用自然语言表达模糊或明确的目标。
2. 主 Agent 按需提供候选方向、对比方案、编辑建议或直接完成合法请求。
3. 作者可以选择、排除、补充偏好、调整目标或要求“换一组”。
4. 系统保留真实作者输入与已绑定的当前任务参数；不要求固定槽位填写顺序。
5. 仅实际策略要求作者裁决时，通过已有问题/确认/采纳契约展示必要信息、范围与影响，不因属于某创作阶段而强制停等。

因此，Clarification Card 不应默认表现为空白输入框集合；它可以是：

- 候选方向卡
- 多方案对比卡
- “我先帮你拟 3 个方向”的建议卡
- 带有“更像 A / B / C”“都不对，换一组”“我补充偏好”的选择卡

只有当作者已经明确知道答案时，UI 才应允许直接填入或口述 slot 值。

---

## 4. 首批核心流程定义

### 4.1 立项引导 (Work Seed Flow)
- **触发意图**：项目初始化/创建新书。
- **必要槽位**：题材 / 类型、核心卖点、目标读者。
- **UI 表现**：
  - 若作者只说“开本新书”，系统需以编辑口吻进入共同定位，而不是直接要求作者填写表单。
  - 如果作者无法明确说出类型、核心卖点或目标读者，系统应提供可选择的方向、追问创作偏好，并把作者的模糊回答整理成候选 slot 值。
  - 若实际权威立项写入需要作者裁决，呈现整理后的立项候选、范围和效果；仅讨论方向或生成暂态候选不额外强制确认。

#### 4.1.1 作者不清楚定位时的探索路径

capability / slot contract 要求 `genre`、`core_selling_point`、`target_reader` 在执行前必须具备，但这不意味着 UI 必须把它们做成生硬表单。

对于新作者或尚未形成清晰定位的作者，立项引导必须支持“探索式补槽”：

```text
作者：我想开本新书，但还没想好具体方向。

系统：没问题，我们先不用急着定死。你可以先告诉我更接近哪一种感觉：
  A. 升级变强，主角一路破局
  B. 悬疑解谜，靠线索推进
  C. 群像经营，重关系和势力变化
  D. 情绪爽点优先，先抓读者期待

系统根据回答生成候选：
  genre = 科幻悬疑 / 赛博朋克
  core_selling_point = 底层黑客破解城市级阴谋
  target_reader = 喜欢快节奏、强悬念和升级爽点的男频读者

系统：这是我先帮你归纳的立项方向，你可以直接确认，也可以让我换一组。
```

设计要求：

1. Clarification Card 可以展示“候选方向”而不是空白字段。
2. `genre` 可以由作者选择、口述或由系统根据偏好归纳为 `enum_or_text`。
3. `core_selling_point` 可以先由系统生成候选文案，再由作者确认或修改。
4. `target_reader` 不应要求作者理解平台运营术语；系统可以用“读者期待 / 爽点偏好 / 阅读口味”来反推。
5. 在满足真实权威写入/采纳边界前，模型提出的立项值保持候选，不得直接写入作品。
6. 如果作者明确表示“你帮我定”，主 Agent 可以提出适合的方向或候选；是否需要选择或确认依实际效果与权限决定。

| 中文呈现 | slot | requiredness | 缺失时 |
| --- | --- | --- | --- |
| 题材 / 类型 | `genre` | required_to_execute | clarification；可通过候选方向辅助选择 |
| 核心卖点 | `core_selling_point` | required_to_execute | clarification；可由系统先生成候选卖点 |
| 目标读者 | `target_reader` | required_to_execute | clarification；可由读者期待 / 爽点偏好反推 |
| 语气偏好 | `tone_preference` | optional_preference | 不单独追问 |
| 参考作品 | `reference_works` | optional_preference | 不单独追问 |

#### 4.1.2 立项确认卡要求

当探索式补槽完成后，Confirmation Card 不应只显示 slot 字段名，而应以作者能理解的创作语言展示：

| 确认项 | 来源 slot | 推荐展示 |
| --- | --- | --- |
| 作品方向 | `genre` | “赛博朋克 + 悬疑升级” |
| 核心钩子 | `core_selling_point` | “底层黑客发现城市记忆被财阀篡改” |
| 目标读者 | `target_reader` | “喜欢快节奏破局、强悬念和升级爽点的男频读者” |
| 可选语气 | `tone_preference` | “冷峻、压迫感强，但节奏要快” |

确认卡动作建议：

- `confirm`：确认这个方向
- `revise`：换一组方向
- `answer`：补充更多偏好
- `dismiss`：暂不立项

### 4.2 新卷 / 新章规划 (Volume/Chapter Planning Flow)
- **触发意图**：新增卷/章。
- **必要槽位**：目标作品 / 卷 / 章引用；如果进入场景级规划，还需要场景边界。
- **UI 表现**：
  - 如果作者尚未确定方向，主 Agent 按需读取真实作品状态并提出有价值的推进方向；明确的合法目标可以直接执行。
  - 作者可以选择、混合、排除方向或调整目标。
  - 卷章规划候选经实际采纳/确认边界进入权威作品结构，不强制经过另一张流程确认卡。
  - 前文伏笔与状态按实际信息缺口求证，不固定预装所有材料。

#### 4.2.1 作者没想好新卷目标时的探索路径

新卷 / 新章规划常见情况是：作者知道“要继续写”，但并不知道下一卷核心目标、冲突或节奏应该是什么。此时 UI 应支持“续作方向探索”：

```text
作者：第一卷结束了，开第二卷吧。

系统：可以。基于第一卷结尾，目前有三种自然推进方向：
  A. 追查导师怀表：延续悬疑线，主角主动进入更大的遗迹网络
  B. 财阀反扑：把外部压力推高，让主角被迫暴露能力
  C. 新城市篇：换地图，扩大世界观，同时埋下导师真正身份

系统：你更想让第二卷承担哪种作用？也可以说“更爽一点”“更悬疑一点”或“换一组”。
```

设计要求：

1. `work_ref`、`volume_ref`、`chapter_ref` 能从当前上下文高置信推断时，不应打断作者询问。
2. 新卷 / 新章的“核心目标”不应作为作者必须手填的字段；它应由系统结合当前结构、伏笔、未解决冲突生成候选。
3. 候选方向必须说明它会推进什么：主线、人物、世界观、爽点、伏笔回收或商业节奏。
4. 如果作者只提供情绪偏好，如“更燃一点”“别太压抑”“节奏快点”，系统应转译为规划候选，而不是追问专业术语。
5. 需要作者裁决时，呈现真实卷 / 章目标、影响范围与下一步输出；否则直接按已有授权推进合法候选。

| 中文呈现 | slot | requiredness | 缺失时 |
| --- | --- | --- | --- |
| 作品引用 | `work_ref` | required_to_execute | 可从当前 work 高置信推断；冲突时 clarification |
| 目标卷 | `volume_ref` | required_to_execute | clarification 或从当前卷推断 |
| 目标章节 | `chapter_ref` | required_to_execute | clarification 或从当前章节推断 |
| arc 分组 | `arc_ref` / `arc_refs` | optional_preference | 不单独追问 |
| 大纲深度 | `outline_depth` | optional_preference | 使用默认策略 |
| 场景边界 | `scene_boundary` | required_to_execute（场景流程） | clarification |

#### 4.2.2 新卷 / 新章确认卡要求

Confirmation Card 应以创作决策语言收束，而不是只列 slot：

| 确认项 | 来源 | 推荐展示 |
| --- | --- | --- |
| 推进方向 | 系统候选 + 作者选择 | “第二卷主打财阀反扑，外部压力升级” |
| 主线作用 | 当前结构 / 伏笔 / 作者偏好 | “把导师怀表线索从个人谜团扩大到城市级阴谋” |
| 章节或卷范围 | `volume_ref` / `chapter_ref` | “第二卷草纲，先生成 8-10 章规划” |
| 风险提醒 | quality / continuity context | “需要避免过早揭示导师身份，否则第一卷悬念回收会变弱” |

确认卡动作建议：

- `confirm`：按这个方向生成
- `revise`：换一组方向
- `answer`：补充偏好
- `dismiss`：暂不规划

### 4.3 风格样本导入 (Style Sample Injection Flow)
- **触发意图**：提供文风参考。
- **必要槽位**：文本样本、作者希望提取的风格特征（选填或系统推断）。
- **UI 表现**：
  - 主 Agent 按作者目标分析样本，提供有真实来源的文风建议；将规则纳入权威偏好时沿既有采纳/授权边界。

| 中文呈现 | slot | requiredness | 缺失时 |
| --- | --- | --- | --- |
| 风格样本来源 | `style_sample_source` | required_to_execute | clarification |
| 偏好范围 | `preference_range` | required_to_execute | clarification |
| 风格适用范围 | `style_scope` | optional_preference | 可后续补充 |

### 4.4 长跑启动前确认 (Long-run Pre-flight Confirmation)
- **触发意图**：启动批量生成、推演等高预算操作。
- **UI 表现**：
  - 批量生成或持续执行的实际范围、风险、预算由现运行契约和授权事实核定，不仅按任务名称判为高风险。
  - 实际门禁要求作者裁决时，清楚展示目标范围、预算和预期效果；未获权不得执行。
  - 已有合法授权内的自主多步工作无需为了进入某个旧阶段再次确认。

| 中文呈现 | slot | requiredness | 缺失时 |
| --- | --- | --- | --- |
| 续写 / 推演范围 | `continuation_range` | required_to_execute | clarification |
| checkpoint 条件 | `checkpoint_condition` | required_to_execute（RUN_UNTIL_CHECKPOINT） | clarification |
| checkpoint 间隔 | `checkpoint_interval` | optional_preference | 使用默认策略 |
| 目标字数 | `target_word_count` | optional_preference | 不单独追问 |
| 最大预算提示 | `max_budget_hint` | optional_preference | 无则系统估算后 confirmation |

---

**场景使用规则**：§4 的题材、卷章、续写、目标字数等约束只在相应真实业务效果需要时生效；“先给候选”“确认后执行”等建议不是预设流程。不得由 UI 按钮或自然语言词表决定 capability/profile，不得为满足此处示例新增无必要的模型调用或拦截直接合法答复。具体权威契约优先于旧术语；当前不成立的 slot 或 card 随真实消费者迁移，独立业务判据保留。

## 5. 验收标准约束

1. 每个验收场景须明确真实作者需求及应有业务效果，不以 intent catalog 命中或固定步骤经过作为成功条件。
2. 执行所需信息须符合现行能力契约；真实可求证的事实由主 Agent 按需求证。
3. 缺失且不能合法取得的必要信息须诚实询问作者，不允许 UI 补造默认假数据执行。
4. 真实高风险/授权或预算门要求裁决时必须阻断并使用既有交互契约；不因场景示例强制确认。

# B97 · 作者创作素材的跨作品复用

**状态**：**todo（仅 CP0 设计）**。作者已在 Issue #3 指定先核产品语义和第一个真实场景，评审通过后再决定实施。当前排期见 [NEXT](../NEXT.md)。[需求原文](https://github.com/tongsh6/ai-novel-studio/issues/3)

## 来源与责任

作者积累的一段对白，可以授权给某一本小说用作灵感。对白原件、模型对它的理解、新书中待采纳的候选，各自有来源和用途。现行档案读取按作品隔离，主 Agent 可探索本书材料，已确认的作品事实经作者采纳写入。目前没有找到作者将同一份独立素材选择性关联到不同作品的产品入口。[模型交互契约](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md) · [现行档案读取边界](../../apps/novel_persistence/lib/novel_persistence/work_archive_repo.ex) · [桌面能力图谱](../../docs/design/00f-capability-atlas.md)

| 相邻需求 | 分工 |
|---|---|
| [B79 书稿导入](B79-work-import-and-analysis.md) | 把已有小说迁入一部作品并接着写，负责导入书稿及分析建档。 |
| [B55 风格对象](B55-style-objects-and-consumption.md) | 有实际消费者时，负责风格样本、偏好版本和反馈。单个收藏片段的用途由作者决定。 |
| [Q3C 原文登记](Q3C-author-content-materialization.md#现行原文登记) | 负责会话中作者原话的来源与候选字节。B97 负责独立原件与作品之间的授权关联。 |
| [B98 单书资料库](B98-work-reference-library.md) | 管理特定作品的参考材料、分类和外部出处，作用范围限于该书。 |

## CP0 的交付与退出

**四层落实与验收**　作者有一段私人对白，只授权甲书借用作灵感，随后撤回。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 界定个人原件、主创理解和新创作各自身份。 | 样例能分辨引用和改写，不把获准参考当成作者已同意入书。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 查现有材料读取、作品绑定及采用入口，说明跨作品复用缺口。 | 能解释作者如何指定和退出授权，不默认开放跨书工具。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-author-request-messages.md#templates) | 说明可见作品、允许用途、原件版本和撤回后的可用范围。 | 对照未获准的乙书、获准的甲书与撤回后请求，标清未决范围。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 分开素材所有、允许使用和正式采用。评审撤回对已生成内容的影响。 | 不得默认删除原件或既有作品，未裁决的历史使用规则单列。 |

**CP0 设计验收**　只评审一份原件的授权、引用、采纳和撤回流程，以及与[本书资料库](B98-work-reference-library.md)的分工。留待决定的行为不写成已开放能力。

1. 用一个明确例子核定原始素材、作者授权使用它的作品、模型提炼和作者采纳之间的关系。先查现行材料读取、作品隔离、采纳与撤回路径，再决定最少需要增加什么。具体存储与界面方案留给设计评审。
2. 约定首个可观察结果。作者保存一段原文并仅给甲书启用，模型在甲书创作时按需读取，后续实际请求和候选可核对引用。作者采纳或拒绝后，作品结果与裁决一致。乙书没有这项授权时不能取得该素材。长期风格偏好须有独立依据。
3. 将上述边界、独立反例和现有设计落点交作者评审。当前只登记设计工作。真实桌面、模型和数据验证属于评审后的实施阶段，跨作品长期学习的价值仍待真实创作与作者评价。

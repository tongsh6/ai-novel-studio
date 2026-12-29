# B100 · 多模态创作能力设计（首个场景：小说封面）

**状态**：**todo（仅 CP0 设计）**。2026-12-10 作者展示《天龙八部神游记》的传统版画风封面，发现视觉创作能力缺口，并要求先登记任务。此处登记待设计的需求及其退出判据，不冻结领域方案、实施切分或技术选型，不授权开发。排期见 [NEXT](../NEXT.md)，不打断当前主线。

## 需求与目标

作者在现有小说创作工作台内，能够围绕当前作品通过自然语言进行视觉创作。以实际封面为首个消费者，核定已有图像导入、基于作品上下文生成、指定原图修改、作者选择正式封面的产品语义，并检验统一创作 Agent 的能力扩展性。人物、场景插画及图片参与文字创作是待核后续方向，不预先承诺实现。目标不是另建绘图工作台、通用多媒体平台或独立视觉 Agent。

上位依据：[愿景与统一创作 Agent](../../docs/design/00-vision-and-engineering-roadmap.md) · [实现态能力图谱](../../docs/design/00f-capability-atlas.md) · [现行模型交互契约](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md)。

## CP0 · 先设计，再安排实施

**四层落实与验收**　以同书封面为例，区分导入已有图、生成新图、改指定图和选正式封面。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 核主创能否理解作者的视觉意图，保留作者选定正式封面的决定。 | 能说明仅讨论构图与实际生成、选择的不同结果。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 查已有资源与创作入口，列出实际缺口和复用条件。 | 能比较几种操作各需什么输入和反馈，暂不冻结新工具或供应商。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-current-manuscript-messages.md#template) | 说明当前作品、风格依据、原图、所选版本和实际能力如何确定。 | 两张相似图可区分，缺原图或不支持编辑时有清楚的处理说明。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-author-authorization-checks.md#principles) | 分别核素材来源、允许用途、修改范围以及正式替换授权。 | 示例中预览不改正式封面，失败或取消能保留原图。 |

**CP0 设计验收**　只评审首个真实需求、能力边界、待裁决问题和将来证明方法。没有自动启动图像生成、接入或产品实施。

1. **产品语义**：从实际封面需求独立定义作者可观察目标、正反例及非目标；区分原始素材、参考用途、创作候选、正式封面和作品事实。不同业务角色不预设为不同实体或表。
2. **现状审计与查重**：沿愿景、元原则、设计、任务与真实实现，核对 [AgentTools](../../apps/novel_application/lib/novel_application/agent_tools.ex)、[RequestIR](../../apps/novel_common/lib/novel_common/request_ir.ex)、[CapabilityProfile](../../apps/novel_common/lib/novel_common/capability_profile.ex)、现行候选采纳/作者动作、[CreativeMaterialRepo](../../apps/novel_persistence/lib/novel_persistence/creative_material_repo.ex)、[Work](../../apps/novel_persistence/lib/novel_persistence/schemas/work.ex)、Tauri 文件导入及受控展示边界。初步只读检查发现现有 RequestIR 无独立图像块，Work 无封面字段，CapabilityProfile 基于真实 adapter 派生现有 AgentRun 必备能力；不据此直接决定修改方案。遵循 [ADR-0036](../../docs/design/adr/ADR-0036-streaming-markdown-presentation.md) 的安全展示边界，不以放开任意远程图片实现预览。
3. **相邻职责与方案比较**：[B97](B97-author-creative-assets.md) 负责作者独立素材的跨作品授权，[B98](B98-work-reference-library.md) 负责单作品参考资料；共同的原件身份、来源、引用、存储和授权只核定一个责任归属，不新建三套资产体系，不预设两个任务必须全部实现才可做封面。比较应用工具调用与原生多模态请求在真实场景中的必要性、成本、限制；主 Agent 与视觉执行模型可以不同，但具体能力路由、供应商协议、存储及 UI 方案待证据支持后裁决。普通文本 Agent 不应被无关图像能力阻断。
4. **设计交付与评审**：在既有 docs/design/ 责任文档中形成必要的领域、能力、协议、运行、UI 和验收设计，按需提出 ADR；明确真实权限、来源与版本、作者裁决、失败/取消/重启、费用和资源生命周期。设计核定并经作者评审后，才按承重竖切面确定实施任务、依赖、验收及顺序；当前不提前拆 CP1–CP5，不新增平行设计目录。

## 初始验收方向（待设计细化，非冻结合同）

- 以《天龙八部神游记》封面为例：基于真实作品材料生成实际图像；后续指定上一张图调整时使用正确原件，而非无关联重生成。
- 图片候选不会静默成为正式封面；作者采纳、舍弃、替换与重启后的作品事实一致。图片参考中的推断不自动成为小说设定，未授权的其他作品素材不可读。
- 缺少图像能力或真实调用失败时诚实说明，不伪造结果；取消、失败不误替换正式封面、不盲目重复付费调用、不遗留无主临时资源。正常文字创作不受影响。
- 实施验收遵循真实 Tauri 产品、真实模型及持久化证据要求；书名准确性、风格和修改效果另以实际产物及作者评价核定。不用浏览器代签，不建新验收框架。付费调用、真实作者数据变更、新建数据库或工作树等分别遵循既有授权规则。

## 当前进度与恢复

目前仅登记需求和 CP0，完整设计、供应商协议、实体查重、存储选型、正式实施计划均未完成。下一步为按当时的 AGENTS、项目画像和 NEXT 开始 CP0 设计。退出条件为上位目标、独立验收标准、唯一职责、必要方案与取舍、真实实施前提均已核定并提交作者评审；不以登记或设计完成代签产品能力。
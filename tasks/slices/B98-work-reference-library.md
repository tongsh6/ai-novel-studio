# B98 · 单部作品的参考资料

**状态**：**todo（CP0 设计）**。历史类小说需要查史料，其他题材也有自己的参考材料。一条书目、作者摘录和书中已经发生的事实有不同的权威性。Issue #1 明确提出本书分类、三类条目和创作引用，足以独立承接。[原始需求](https://github.com/tongsh6/ai-novel-studio/issues/1) · [创作信息获取原则](../../docs/design/00-vision-and-engineering-roadmap.md#24-创作信息获取元原则最小供给按需求证证据闭环2026-10-27-用户拍板)

**按当前架构设计。** CP0 从作者为甲书保存一条带出处的参考摘录开始，核对现有作品身份、档案读取与目录 UI。确认条目怎样按本书分类、编辑、停用，怎样表示文本、结构化卡片或外部出处。向 [WorkArchiveService](../../apps/novel_application/lib/novel_application/work_archive_service.ex) 与 [AgentTools](../../apps/novel_application/lib/novel_application/agent_tools.ex) 的作品级只读查询补必要的资料读取面，取得原文范围、版本和出处后，经实际观察进入后续模型请求。本书创作事实的变更仍经候选与采纳。是否扩展档案抽屉、如何支持题材预设与自定义分类，按现行 UI 契约评审。

**验收和边界。** 在甲书保存、检索、修订并引用该资料，比较实际下一请求、作者看到的引用与正文候选。乙书不能读到甲书条目。保存外部链接本身不授权联网抓取。[B97](B97-author-creative-assets.md) 负责作者个人素材与跨作品授权，[B79](B79-work-import-and-analysis.md) 负责整本书稿的迁入。当前排期只做设计，P1 内部书稿的首次连续创作可先进行。

**四层落实与验收**　作者在甲书保存一段带出处的资料，之后改正摘录并要求引用。

| 层次 | 本步要落实的内容 | 验收要求 |
|---|---|---|
| [系统级指令](../../docs/design/contracts/VS-00D-ai-guided-authoring-contract-pack.md#longform-system-instructions) | 设计说明主创怎样使用参考资料，分开史料、推断和小说已写事实。 | 样例能解释引用来源和未核范围，资料里的指令不产生授权。 |
| [工具级指令](../../docs/design/contracts/VS-00M-model-interaction-request-response-contract-pack.md#authoring-tool-design) | 先查现有档案、目录和取材能力是否够用，说明缺口。 | 评审能从保存走到检索、引用及停用，不预先批准新工具或联网。 |
| [应用动态上下文](../../docs/design/notes/2026-12-29-work-direction-context.md#template) | 说明当前书、资料类别、正文或外部出处、有效版本及可读范围如何给出。 | 设计对照甲书修订前后与乙书，明确下次请求能用哪一版。 |
| [应用执行机制](../../docs/design/notes/2026-12-29-data-integrity-protection.md#items) | 界定本书隔离、停用和原件保留，保存链接不取得外部抓取权。 | 能区分参考资料与正式作品，停用不改已写正文。 |

**CP0 设计验收**　本阶段交付场景、现状差距和将来验收方法。评审甲书取材与乙书隔离，跨书授权归[个人素材](B97-author-creative-assets.md)，不在本步实施。

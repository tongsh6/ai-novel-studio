# B98 · 单部作品的参考资料

**状态**：**todo（CP0 设计）**。历史类小说需要查史料，其他题材也有自己的参考材料。一条书目、作者摘录和书中已经发生的事实有不同的权威性。Issue #1 明确提出本书分类、三类条目和创作引用，足以独立承接。[原始需求](https://github.com/tongsh6/ai-novel-studio/issues/1) · [创作信息获取原则](../../docs/design/00-vision-and-engineering-roadmap.md#24-创作信息获取元原则最小供给按需求证证据闭环2026-10-27-用户拍板)

**按当前架构设计。** CP0 从作者为甲书保存一条带出处的参考摘录开始，核对现有作品身份、档案读取与目录 UI。确认条目怎样按本书分类、编辑、停用，怎样表示文本、结构化卡片或外部出处。向 [WorkArchiveService](../../apps/novel_application/lib/novel_application/work_archive_service.ex) 与 [AgentTools](../../apps/novel_application/lib/novel_application/agent_tools.ex) 的作品级只读查询补必要的资料读取面，取得原文范围、版本和出处后，经实际观察进入后续模型请求。本书创作事实的变更仍经候选与采纳。是否扩展档案抽屉、如何支持题材预设与自定义分类，按现行 UI 契约评审。

**验收和边界。** 在甲书保存、检索、修订并引用该资料，比较实际下一请求、作者看到的引用与正文候选。乙书不能读到甲书条目。保存外部链接本身不授权联网抓取。[B97](B97-author-creative-assets.md) 负责作者个人素材与跨作品授权，[B79](B79-work-import-and-analysis.md) 负责整本书稿的迁入。当前排期只做设计，P1 内部书稿的首次连续创作可先进行。

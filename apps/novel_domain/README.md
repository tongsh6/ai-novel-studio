# NovelDomain

- [CandidateLineage](lib/novel_domain/candidate_lineage.ex) 按真实交付、修订及作者手改来源区分版本、讨论起点和采纳后可结束的原稿。
- [CandidateVersion](lib/novel_domain/candidate_version.ex) 核对候选的交付、内容、目标和采纳凭据。
- [CandidateAttention](lib/novel_domain/candidate_attention.ex) 决定每稿的关注动作、比较选择及回执语义。

- [WorkProfile](lib/novel_domain/work_profile.ex) 统一作品概况和全书规划的提案、采纳字段和版本范围。

**TODO: Add description**

## Installation

If [available in Hex](https://hex.pm/docs/publish), the package can be installed
by adding `novel_domain` to your list of dependencies in `mix.exs`:

```elixir
def deps do
  [
    {:novel_domain, "~> 0.1.0"}
  ]
end
```

Documentation can be generated with [ExDoc](https://github.com/elixir-lang/ex_doc)
and published on [HexDocs](https://hexdocs.pm). Once published, the docs can
be found at <https://hexdocs.pm/novel_domain>.


## 分段计划

- [ProseFormatting](lib/novel_domain/prose_formatting.ex)：ADR-0029的纯边界视图与换行应用，供Application预览及Persistence采纳复算。
- [算法测试](test/novel_domain/prose_formatting_test.exs)：非换行字节保真、Unicode、原换行、过期及非法计划。

## B44 维护类 artifact 生命周期

- 已停用自动章摘要，章节设计与正文独立保留。采纳状态变更由 `AdoptionStatus` 约束。
- [测试](test/novel_domain/maintenance_artifact_status_test.exs)：通用矩阵仍合法/仍非法、仅新增一条、无循环依赖由 xref 门禁覆盖。

## B47 对象级 canon freshness

- [CanonFreshness](lib/novel_domain/canon_freshness.ex)：纯函数 `assess/3`——比较候选声明基线（B28/B36/ADR-0029 章正文版本 + format digest、B29 角色 fingerprint）与当前持久 canon 快照，返回 `fresh|stale|conflict|missing|unavailable` + reason codes + expected/current；不读候选自报 `canon_conflicts`、不读 LLM 文案，未知对象显式 `unsupported_canon_object`。
- [测试](test/novel_domain/canon_freshness_test.exs)：版本过期/未覆盖片段冲突/内容变化/角色 fingerprint/缺失与不可用/未知对象；契约见 `tasks/slices/B47-canon-freshness-and-conflict-detection.md` §6。

## B93 正文候选与作品结构

- [ProseCandidate](lib/novel_domain/prose_candidate.ex)：现役正文候选统一执行契约，组合各模式实际依据。
- [ProseCreation](lib/novel_domain/prose_creation.ex)：显式章/场身份、结构组合与首稿目标计划。
- [ProseRevision](lib/novel_domain/prose_revision.ex)：真实原文分页、连续选区及精确修订。
- [ProseText](lib/novel_domain/prose_text.ex)：正式正文是否存在、跨场正文拼合及分隔符，由阅读、修订和导出共同消费。
- [WorkStructure](lib/novel_domain/work_structure.ex)、[StructureProposal](lib/novel_domain/structure_proposal.ex)：真实位置、内容挂接关系及稳定身份提案。

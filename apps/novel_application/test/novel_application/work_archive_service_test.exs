defmodule NovelApplication.WorkArchiveServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox

  alias NovelApplication.{
    AuthoringReadMaterials,
    AuthoringTranscript,
    CharacterProfile,
    ExplorationService,
    JudgmentProtocol,
    ObservationQualification,
    WorkArchiveService,
    WorkService
  }

  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Projection
  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.Enums.MemorySourceType
  alias NovelFoundation.Enums.MemoryStatus
  alias NovelFoundation.Enums.MemoryType
  alias NovelPersistence.Repo
  alias NovelPersistence.Schemas.Chapter
  alias NovelPersistence.Schemas.Character
  alias NovelPersistence.Schemas.Draft
  alias NovelPersistence.Schemas.MemoryItem
  alias NovelPersistence.Schemas.Scene
  alias NovelPersistence.Schemas.Volume

  setup do
    :ok = Sandbox.checkout(Repo)
    :ok
  end

  test "archive reads are scoped to accepted and confirmed facts for one work" do
    {:ok, work} = WorkService.create(%{"title" => "真实档案"})
    {:ok, other_work} = WorkService.create(%{"title" => "其他作品"})

    insert_character(work.id, "林澈", AdoptionStatus.accepted())
    insert_character(work.id, "草稿角色", AdoptionStatus.tentative())
    insert_character(other_work.id, "串线角色", AdoptionStatus.accepted())

    insert_memory(work.id, MemoryType.foreshadowing(), "林澈背后的旧伤", ["主线"])
    insert_memory(work.id, MemoryType.world_rule(), "灵能不能治愈记忆损伤", ["硬规则"])
    insert_memory(work.id, MemoryType.idea(), "未确认灵感", ["草稿"])
    insert_memory(work.id, MemoryType.world_rule(), "已经废弃的规则", ["废弃"], false)
    insert_memory(other_work.id, MemoryType.world_rule(), "其他作品规则", ["串线"])

    %{volume: _volume, chapter: _chapter, scene: scene} = insert_structure(work.id)
    insert_draft(work.id, scene.id, "已采纳正文", AdoptionStatus.accepted())
    insert_draft(work.id, scene.id, "待采纳正文", AdoptionStatus.tentative())

    assert [
             %{
               name: "林澈",
               aliases: [],
               status: "ACCEPTED",
               updated_at: character_updated_at
             }
           ] = WorkArchiveService.characters(work.id)

    assert is_binary(character_updated_at)

    assert [
             %{
               content: "林澈背后的旧伤",
               tags: ["主线"],
               status: "CONFIRMED",
               scope: "WORK",
               source_type: "AUTHOR_CONFIRMED",
               locked: false,
               recallable: true,
               reference_count: 0,
               version: 1,
               weight: weight,
               confidence: confidence,
               updated_at: memory_updated_at
             }
           ] = WorkArchiveService.foreshadowing(work.id)

    assert is_float(weight)
    assert is_float(confidence)
    assert is_binary(memory_updated_at)

    assert [%{content: "灵能不能治愈记忆损伤", tags: ["硬规则"], status: "CONFIRMED"}] =
             WorkArchiveService.rules(work.id)

    assert %{
             volumes: 1,
             chapters: 1,
             characters: 1,
             memory_items: 3,
             drafts_total: 2,
             drafts_accepted: 1,
             words_total: word_count
           } = WorkArchiveService.stats(work.id)

    assert word_count > 0
  end

  test "统计零匹配与规则空结果只证明实际筛选范围，不暴露未供应材料" do
    {:ok, work} = WorkService.create(%{"title" => "统计选择边界", "premise" => "井水不可在白昼饮用"})
    {:ok, foreign} = WorkService.create(%{"title" => "他作"})
    %{scene: scene} = insert_structure(work.id)
    insert_draft(work.id, scene.id, "夜里必须避开井口。", AdoptionStatus.accepted())

    excluded = insert_memory(work.id, MemoryType.world_rule(), "不召回的已确认约定", [], false)
    draft = insert_memory(work.id, MemoryType.constraint(), "尚未确认的约定", [])
    draft |> Ecto.Changeset.change(status: MemoryStatus.draft()) |> Repo.update!()
    insert_memory(foreign.id, MemoryType.world_rule(), "他作唯一约定", [])

    assert WorkArchiveService.stats(work.id).memory_items == 0
    assert Repo.get!(MemoryItem, excluded.id).status == MemoryStatus.confirmed()

    assert {:ok, stats} = ExplorationService.run(work.id, "archive_read", "stats")
    assert stats.refs == ["archive:stats"]
    assert stats.summary =~ "已确认或稳定且标记可召回的记忆条目数 0"

    assert stats.coverage.memory_selection == %{
             status_in: ["CONFIRMED", "STABILIZED"],
             recallable: true,
             chapter_validity_filter: "not_applied"
           }

    assert stats.omissions == ["本次仅供应条目计数与字数，未供应记忆内容、其他档案内容、正文或历史会话原文。"]
    assert stats.outcome == :observed
    assert {:ok, empty} = ExplorationService.run(work.id, "archive_read", "rules")
    assert empty.outcome == :empty_result
    assert empty.refs == []
    assert empty.versions == %{}
    assert empty.coverage.total_matching_items == 0

    assert empty.coverage.memory_selection ==
             Map.put(stats.coverage.memory_selection, :type_in, [
               "WORLD_RULE",
               "CONSTRAINT",
               "STYLE_RULE"
             ])

    assert empty.omissions == ["本次仅供应该类型且符合筛选条件的记忆页，未供应其他档案内容、正文或历史会话原文。"]

    for observation <- [stats, empty] do
      request = material_identity_request(work.id, observation.query, observation)
      assert [leaf] = RequestIR.visible_observations(request)

      assert leaf.coverage["memory_selection"] ==
               RequestIR.json_value(observation.coverage.memory_selection)

      assert leaf.omissions == observation.omissions

      for target <- ~w(chat_completions responses_api anthropic_messages) do
        assert {:ok, wire} = Projection.project(request, target)
        bytes = Jason.encode!(wire)
        assert bytes =~ "memory_selection"
        assert bytes =~ "chapter_validity_filter"
        assert bytes =~ "CONFIRMED"
        assert bytes =~ "STABILIZED"
        assert bytes =~ hd(observation.omissions)
        refute bytes =~ "不召回的已确认约定"
        refute bytes =~ "尚未确认的约定"
        refute bytes =~ "他作唯一约定"
        refute bytes =~ "井水不可在白昼饮用"
        refute bytes =~ "夜里必须避开井口。"
      end
    end

    rule =
      insert_memory(work.id, MemoryType.style_rule(), "作者确认风格", [])
      |> Ecto.Changeset.change(status: MemoryStatus.stabilized())
      |> Repo.update!()

    insert_memory(work.id, MemoryType.foreshadowing(), "伏笔不属于规则面", [])
    assert WorkArchiveService.stats(work.id).memory_items == 2
    assert {:ok, rules} = ExplorationService.run(work.id, "archive_read", "rules")
    assert rules.outcome == :observed
    assert rules.coverage.total_matching_items == 1
    assert rules.coverage.memory_selection == empty.coverage.memory_selection
    assert rules.refs == ["memory:#{rule.id}"]
    assert rules.summary == "作者确认风格"
  end

  test "profile exposes work seed fields without internal ids" do
    {:ok, work} =
      WorkService.create(%{
        "title" => "灵源纪元",
        "genre" => "东方玄幻",
        "core_selling_point" => "灵源矿区真相",
        "target_reader" => "喜欢升级悬疑的读者",
        "tone_preference" => "紧张热血"
      })

    assert %{
             title: "灵源纪元",
             genre: "东方玄幻",
             core_selling_point: "灵源矿区真相",
             target_reader: "喜欢升级悬疑的读者",
             tone_preference: "紧张热血",
             status: "TENTATIVE",
             revision: revision,
             updated_at: updated_at
           } = WorkArchiveService.profile(work.id)

    assert is_integer(revision)
    assert is_binary(updated_at)
    refute Map.has_key?(WorkArchiveService.profile(work.id), :id)
    refute inspect(WorkArchiveService.profile(work.id)) =~ work.id
  end

  test "placeholder work ids return empty archive data instead of examples" do
    assert [] = WorkArchiveService.characters("lobby")
    assert [] = WorkArchiveService.foreshadowing("lobby")
    assert [] = WorkArchiveService.rules("lobby")
    assert WorkArchiveService.profile("lobby") == %{}

    assert %{
             volumes: 0,
             chapters: 0,
             characters: 0,
             memory_items: 0,
             drafts_total: 0,
             drafts_accepted: 0
           } = WorkArchiveService.stats("lobby")
  end

  @tag :scope_archive_index
  test "按需轻量目录一次回答多人主角身份，未标记及未采纳人物不被推定为主角" do
    {:ok, work} = WorkService.create(%{"title" => "多主角身份"})
    {:ok, foreign} = WorkService.create(%{"title" => "他作主角"})

    first =
      Repo.insert!(%Character{
        work_id: work.id,
        name: "林澈",
        narrative_role: "PROTAGONIST",
        status: "ACCEPTED",
        summary: "仅详情可读"
      })

    second =
      Repo.insert!(%Character{
        work_id: work.id,
        name: "顾青",
        narrative_role: "PROTAGONIST",
        status: "EDITED_ACCEPTED"
      })

    unmarked =
      Repo.insert!(%Character{
        work_id: work.id,
        name: "无标记人物",
        role: "传闻中的主角",
        status: "ACCEPTED"
      })

    hidden =
      Repo.insert!(%Character{
        work_id: work.id,
        name: "待采纳主角",
        narrative_role: "PROTAGONIST",
        status: "TENTATIVE"
      })

    outside =
      Repo.insert!(%Character{
        work_id: foreign.id,
        name: "他作主角",
        narrative_role: "PROTAGONIST",
        status: "ACCEPTED"
      })

    assert {:ok, directory} = ExplorationService.run(work.id, "archive_read", "characters")
    rows = directory.facts.characters
    protagonists = Enum.filter(rows, &(&1.narrative_role == "PROTAGONIST"))
    assert Enum.sort(Enum.map(protagonists, & &1.name)) == Enum.sort(["林澈", "顾青"])

    expected_refs = Enum.map([first, second, unmarked], &"character:#{&1.id}")
    assert Enum.sort(Enum.map(rows, & &1.ref)) == Enum.sort(expected_refs)
    assert Enum.sort(directory.refs) == Enum.sort(expected_refs)
    assert directory.facts.total_count == 3
    assert directory.facts.returned_count == 3

    for row <- rows do
      assert Enum.sort(Map.keys(row)) ==
               Enum.sort([:ref, :name, :aliases, :narrative_role, :status])

      refute directory.summary =~ row.ref
    end

    refute directory.summary =~ hidden.id
    refute directory.summary =~ outside.id
    refute directory.summary =~ first.summary
    refute directory.summary =~ "PROTAGONIST"
    refute directory.summary =~ "{"
    assert Enum.all?(rows, &(&1.status in ["ACCEPTED", "EDITED_ACCEPTED"]))
    assert Enum.find(rows, &(&1.ref == "character:#{unmarked.id}")).narrative_role == nil
    assert directory.next_offset == nil
    assert directory.coverage.kind == "directory"

    assert Enum.sort(directory.coverage.complete_fields) ==
             Enum.sort(["ref", "name", "aliases", "narrative_role", "status"])

    refute Map.has_key?(directory.facts, :character)
  end

  @tag :scope_archive
  test "角色目录仅发现同作品已采纳对象，不预装档案正文或取得详情资格" do
    {:ok, work} = WorkService.create(%{"title" => "按需角色"})
    {:ok, other} = WorkService.create(%{"title" => "别的作品"})
    character = profile_character(work.id, "林澈", "不应出现在目录的完整秘密")
    insert_character(work.id, "未采纳人物", AdoptionStatus.tentative())
    insert_character(other.id, "外作品人物", AdoptionStatus.accepted())
    ref = "character:#{character.id}"
    {:ok, current} = NovelPersistence.AdoptionRepository.character_profile_context(work.id, ref)

    assert {:ok, directory} = ExplorationService.run(work.id, "archive_read", "characters")
    assert directory.coverage.kind == "directory"
    assert directory.coverage.facet == "characters"
    assert directory.coverage.work_id == work.id
    assert directory.refs == [ref]
    assert directory.versions == %{ref => current.base_fingerprint}

    assert directory.facts.characters == [
             %{
               ref: ref,
               name: "林澈",
               aliases: ["旧称"],
               narrative_role: "ENSEMBLE_POV",
               status: AdoptionStatus.accepted()
             }
           ]

    assert directory.summary =~ "角色"
    refute directory.summary =~ ref
    refute directory.summary =~ "{"
    refute directory.activity_summary =~ ref
    refute directory.summary =~ character.summary
    refute directory.summary =~ "未采纳人物"
    refute directory.summary =~ "外作品人物"
    refute Map.has_key?(directory.facts, :character)

    assert {:error, :not_observed} =
             CharacterProfile.observed_target(work.id, ref, [canonical_observation(directory)])
  end

  @tag :scope_archive
  test "角色档案资格按真实目录和详情版本核定，保留旧观察原值" do
    {:ok, work} = WorkService.create(%{"title" => "角色材料资格"})
    {:ok, other} = WorkService.create(%{"title" => "其它作品"})
    character = profile_character(work.id, "林澈", "身份基线")
    ref = "character:#{character.id}"

    read = fn query, identity ->
      {:ok, raw} = ExplorationService.run(work.id, "archive_read", query)
      canonical_observation(Map.put(raw, :observation_ref, identity))
    end

    directory = read.("characters", "observation:directory-old")
    detail_query = Jason.encode!(%{facet: "characters", ref: ref, offset: 0})
    detail = read.(detail_query, "observation:detail-old")
    observations = [directory, detail]

    assert ObservationQualification.coverage(work.id, observations) == %{
             "observation:directory-old" => %{"status" => "complete"},
             "observation:detail-old" => %{"status" => "complete"}
           }

    assert ObservationQualification.coverage(other.id, observations) == %{
             "observation:directory-old" => %{"status" => "stale"},
             "observation:detail-old" => %{"status" => "stale"}
           }

    character |> Ecto.Changeset.change(narrative_role: "PROTAGONIST") |> Repo.update!()

    assert ObservationQualification.coverage(work.id, observations) == %{
             "observation:directory-old" => %{"status" => "stale"},
             "observation:detail-old" => %{"status" => "stale"}
           }

    assert detail.content["facts"]["character"]["narrative_role"] == "ENSEMBLE_POV"
    assert detail.status == "ok"

    fresh = read.(detail_query, "observation:detail-new")

    assert fresh.content["facts"]["character"]["narrative_role"] == "PROTAGONIST"

    assert ObservationQualification.coverage(work.id, [detail, fresh]) == %{
             "observation:detail-old" => %{"status" => "stale"},
             "observation:detail-new" => %{"status" => "complete"}
           }
  end

  @tag :scope_archive
  test "原真实空角色目录在新增首个角色后也失效" do
    {:ok, work} = WorkService.create(%{"title" => "空目录资格"})
    {:ok, raw} = ExplorationService.run(work.id, "archive_read", "characters")
    empty = canonical_observation(Map.put(raw, :observation_ref, "observation:empty-directory"))

    assert ObservationQualification.coverage(work.id, [empty]) ==
             %{"observation:empty-directory" => %{"status" => "complete"}}

    profile_character(work.id, "新增角色", "真实事实")

    assert ObservationQualification.coverage(work.id, [empty]) ==
             %{"observation:empty-directory" => %{"status" => "stale"}}
  end

  test "章设计与正文首页的同长度计划改文撤销资格，目录未变仍可复用" do
    {:ok, work} = WorkService.create(%{title: "同长度材料更新"})
    {:ok, foreign} = WorkService.create(%{title: "另一作品"})
    %{chapter: chapter, scene: scene} = insert_structure(work.id)
    chapter = chapter |> Ecto.Changeset.change(summary: "东门会合") |> Repo.update!()
    insert_draft(work.id, scene.id, "已采纳正文未改变", AdoptionStatus.accepted())
    ref = "chapter:#{chapter.id}"

    read = fn tool, query, id ->
      {:ok, raw} = ExplorationService.run(work.id, tool, query)
      canonical_observation(Map.put(raw, :observation_ref, id))
    end

    design_query = Jason.encode!(%{facet: "chapters", ref: ref, offset: 0})
    design = read.("archive_read", design_query, "observation:design")
    page = read.("chapter_read", ref, "observation:prose")
    directory = read.("archive_read", "chapters", "observation:directory")
    observations = [design, page, directory]

    assert design.content["summary"] =~ "东门会合"
    assert page.content["summary"] =~ "东门会合"
    assert design.versions == %{}

    assert ObservationQualification.coverage(work.id, observations) ==
             Map.new(
               ["design", "prose", "directory"],
               &{"observation:" <> &1, %{"status" => "complete"}}
             )

    assert Enum.all?(ObservationQualification.coverage(foreign.id, observations), fn {_, v} ->
             v["status"] == "stale"
           end)

    chapter |> Ecto.Changeset.change(summary: "西门会合") |> Repo.update!()
    fresh = read.("archive_read", design_query, "observation:fresh")
    assert fresh.versions == design.versions
    assert fresh.coverage == design.coverage
    assert fresh.content["facts"] == design.content["facts"]
    assert fresh.content["summary"] =~ "西门会合"

    assert ObservationQualification.coverage(work.id, observations ++ [fresh]) == %{
             "observation:design" => %{"status" => "stale"},
             "observation:prose" => %{"status" => "stale"},
             "observation:directory" => %{"status" => "complete"},
             "observation:fresh" => %{"status" => "complete"}
           }

    assert design.content["summary"] =~ "东门会合"
  end

  @tag :scope_archive_chapter
  test "同名计划章与正文已有章由真实 has_prose 区分，目录不能把待采纳稿算正文" do
    {:ok, work} = WorkService.create(%{"title" => "同名章可发现"})
    %{volume: volume, chapter: planned, scene: planned_scene} = insert_structure(work.id)
    planned = planned |> Ecto.Changeset.change(title: "同名章") |> Repo.update!()
    written = Repo.insert!(%Chapter{work_id: work.id, volume_id: volume.id, title: "同名章", seq: 2})
    scene = Repo.insert!(%Scene{work_id: work.id, chapter_id: written.id, title: "正文场", seq: 1})
    insert_draft(work.id, planned_scene.id, "A章只有未采纳稿", AdoptionStatus.tentative())
    insert_draft(work.id, scene.id, "B章真实已采纳正文", AdoptionStatus.accepted())
    planned_ref = "chapter:#{planned.id}"
    written_ref = "chapter:#{written.id}"

    assert {:ok, directory} = ExplorationService.run(work.id, "archive_read", "chapters")
    rows = directory.facts.chapters
    by_ref = Map.new(rows, &{&1.ref, &1})

    assert rows == [
             %{
               ref: planned_ref,
               seq: 1,
               title: "同名章",
               volume: volume.title,
               volume_ref: "volume:#{volume.id}",
               volume_seq: volume.seq,
               has_prose: false
             },
             %{
               ref: written_ref,
               seq: 2,
               title: "同名章",
               volume: volume.title,
               volume_ref: "volume:#{volume.id}",
               volume_seq: volume.seq,
               has_prose: true
             }
           ]

    assert by_ref[planned_ref].has_prose == false
    assert by_ref[written_ref].has_prose == true
    refute directory.summary =~ planned_ref
    refute directory.summary =~ written_ref
    refute directory.summary =~ "{"
    assert "has_prose" in directory.coverage.complete_fields
    refute directory.summary =~ "B章真实已采纳正文"
    refute directory.summary =~ "A章只有未采纳稿"

    [selected] = Enum.filter(rows, & &1.has_prose)
    assert selected.ref == written_ref

    assert {:ok, detail} =
             ExplorationService.run(
               work.id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: selected.ref, offset: 0})
             )

    assert detail.summary =~ "B章真实已采纳正文"
    refute detail.summary =~ "A章只有未采纳稿"
  end

  @tag :scope_archive
  test "显式章节目录可发现真实章坐标，正文仍经同作品 chapter_read 按需读取" do
    {:ok, work} = WorkService.create(%{"title" => "按需章节"})
    {:ok, other} = WorkService.create(%{"title" => "他作章节"})
    %{volume: volume, chapter: chapter, scene: scene} = insert_structure(work.id)
    %{chapter: foreign} = insert_structure(other.id)
    insert_draft(work.id, scene.id, "已经采纳的正文证据", AdoptionStatus.accepted())
    insert_draft(work.id, scene.id, "未采纳秘密正文", AdoptionStatus.tentative())
    ref = "chapter:#{chapter.id}"

    assert {:ok, directory} = ExplorationService.run(work.id, "archive_read", "chapters")
    assert directory.coverage.kind == "directory"
    assert directory.refs == [ref]

    assert directory.facts.chapters == [
             %{
               ref: ref,
               seq: 1,
               title: chapter.title,
               volume: volume.title,
               volume_ref: "volume:#{volume.id}",
               volume_seq: volume.seq,
               has_prose: true
             }
           ]

    refute directory.summary =~ ref
    refute directory.summary =~ "{"
    refute directory.activity_summary =~ ref
    refute directory.summary =~ foreign.id
    refute directory.summary =~ "已经采纳的正文证据"
    refute directory.summary =~ "未采纳秘密正文"

    assert {:ok, detail} =
             ExplorationService.run(
               work.id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: ref, offset: 0})
             )

    assert detail.summary =~ "已经采纳的正文证据"
    refute detail.summary =~ "未采纳秘密正文"
  end

  @tag :scope_archive
  test "人物详情保留真实指纹与所需完整字段，长摘要逐页可回查且不冒充全档案" do
    {:ok, work} = WorkService.create(%{"title" => "长档案"})
    body = String.duplicate("山雨👩🏽‍🚀é", 2_500) <> "最后一页独有线索"
    character = profile_character(work.id, "林澈", body)
    ref = "character:#{character.id}"
    {:ok, current} = NovelPersistence.AdoptionRepository.character_profile_context(work.id, ref)
    pages = archive_pages(work.id, ref)
    [first | _] = pages

    assert length(pages) > 1
    assert Enum.map_join(pages, & &1.summary) == body
    assert first.coverage.kind == "detail"
    assert first.coverage.work_id == work.id
    assert first.coverage.ref == ref
    assert first.coverage.summary.offset == 0
    assert first.coverage.summary.total_graphemes == String.length(body)
    assert first.coverage.summary.returned_graphemes == String.length(first.summary)
    assert first.coverage.summary.offset_unit == "unicode_grapheme"
    assert first.next_offset == String.length(first.summary)
    assert first.omissions != []
    refute "summary" in first.coverage.complete_fields
    assert first.facts.character == Map.delete(current, :summary)
    assert Enum.all?(pages, &(&1.versions == %{ref => current.base_fingerprint}))
    leaf = canonical_observation(first)
    assert {:ok, bound, ^leaf} = CharacterProfile.observed_target(work.id, ref, [leaf])
    assert bound.base_fingerprint == current.base_fingerprint

    metadata = ExplorationService.observation_metadata(first)
    assert metadata.source_refs == [ref]
    assert metadata.versions == first.versions
    assert metadata.coverage == first.coverage
    assert metadata.omissions == first.omissions
  end

  @tag :scope_archive
  test "人物详情拒绝跨作品、未采纳与不存在对象，不把猜中身份当已读" do
    {:ok, work} = WorkService.create(%{"title" => "目标范围"})
    {:ok, other} = WorkService.create(%{"title" => "外部范围"})
    accepted = profile_character(work.id, "林澈", "当前事实")
    tentative = insert_character(work.id, "未采纳", AdoptionStatus.tentative())
    foreign = insert_character(other.id, "外部人物", AdoptionStatus.accepted())

    for {ref, reason} <- [
          {"character:#{tentative.id}", :target_missing},
          {"character:#{foreign.id}", :cross_work_scope},
          {"character:#{Ecto.UUID.generate()}", :target_missing}
        ] do
      assert {:error, ^reason} =
               ExplorationService.run(work.id, "archive_read", archive_query(ref, 0))
    end

    assert {:error, :not_observed} =
             CharacterProfile.observed_target(work.id, "character:#{accepted.id}", [])
  end

  @tag :scope_archive
  test "档案详情拒绝负偏移、类型伪造与查询内覆盖 work，越界不返回空的完整基线" do
    {:ok, work} = WorkService.create(%{"title" => "严格查询"})
    character = profile_character(work.id, "林澈", "短摘要")
    query = %{facet: "characters", ref: "character:#{character.id}", offset: 0}

    for invalid <- [
          Map.put(query, :offset, -1),
          Map.put(query, :offset, "0"),
          Map.put(query, :work_id, work.id),
          Map.put(query, :offset, 9_999),
          Map.put(query, :ref, 3),
          Map.put(query, :unexpected, true)
        ] do
      assert {:error, _reason} =
               ExplorationService.run(work.id, "archive_read", Jason.encode!(invalid))
    end
  end

  @tag :scope_archive
  test "已读目标字段不完整或旧指纹均拒绝，不能补上后来读取的新基线" do
    {:ok, work} = WorkService.create(%{"title" => "基线不变"})
    character = profile_character(work.id, "林澈", "原始摘要")
    ref = "character:#{character.id}"

    assert {:ok, observed} =
             ExplorationService.run(work.id, "archive_read", archive_query(ref, 0))

    leaf = canonical_observation(observed)
    assert {:error, :not_observed} = CharacterProfile.observed_target(work.id, ref, [observed])

    incomplete =
      update_in(leaf, [:coverage, "complete_fields"], &List.delete(&1, "narrative_role"))

    assert {:error, :incomplete_observation} =
             CharacterProfile.observed_target(work.id, ref, [incomplete])

    for {bad, reason} <- [
          {Map.put(leaf, :source_refs, []), :incomplete_observation},
          {Map.put(leaf, :status, "unavailable"), :incomplete_observation},
          {put_in(leaf, [:coverage, "work_id"], Ecto.UUID.generate()), :cross_work_scope},
          {Map.put(leaf, :versions, %{ref => "not-the-observed-version"}), :stale_base}
        ] do
      assert {:error, ^reason} = CharacterProfile.observed_target(work.id, ref, [bad])
    end

    character |> Ecto.Changeset.change(summary: "作者已经改写摘要") |> Repo.update!()
    assert {:error, :stale_base} = CharacterProfile.observed_target(work.id, ref, [leaf])
  end

  @tag :scope_archive
  test "长目录按完整结构条目续页，摘要与事实共同计入6000字符预算" do
    {:ok, work} = WorkService.create(%{"title" => "完整目录"})

    characters =
      for index <- 1..55 do
        name = String.pad_leading(Integer.to_string(index), 3, "0") <> String.duplicate("名", 90)
        profile_character(work.id, name, "只能经详情读取的正文")
      end

    pages = directory_pages(work.id)
    assert length(pages) > 1
    expected_refs = Enum.map(characters, &"character:#{&1.id}")
    assert Enum.flat_map(pages, & &1.refs) == expected_refs
    rows = Enum.flat_map(pages, & &1.facts.characters)
    assert Enum.map(rows, & &1.ref) == expected_refs
    assert Enum.map(rows, & &1.name) == Enum.map(characters, & &1.name)
    assert length(Enum.uniq_by(rows, & &1.ref)) == 55

    for {page, index} <- Enum.with_index(pages) do
      material = Jason.encode!(%{summary: page.summary, facts: page.facts})
      assert String.length(material) <= 6_000
      assert page.coverage.offset_unit == "item"
      assert page.coverage.total_items == 55
      assert page.coverage.returned_items == length(page.refs)
      assert page.facts.returned_count == length(page.facts.characters)
      assert page.facts.total_count == 55
      assert Enum.map(page.facts.characters, & &1.ref) == page.refs
      assert Enum.sort(Map.keys(page.versions)) == Enum.sort(page.refs)

      expected_offset =
        pages |> Enum.take(index) |> Enum.reduce(0, &(&1.coverage.returned_items + &2))

      assert page.coverage.offset == expected_offset

      if index < length(pages) - 1 do
        assert page.next_offset == expected_offset + length(page.refs)
      else
        assert page.next_offset == nil
      end

      refute page.summary =~ "只能经详情读取的正文"
      refute page.summary =~ "character:"
      refute page.summary =~ "{"
      assert Enum.all?(page.facts.characters, &(not Map.has_key?(&1, :version)))
    end
  end

  test "空目录仍提供空结构名单和覆盖事实，不冒充对象详情" do
    {:ok, work} = WorkService.create(%{"title" => "空目录"})

    for {facet, key} <- [{"characters", :characters}, {"chapters", :chapters}] do
      assert {:ok, directory} = ExplorationService.run(work.id, "archive_read", facet)

      assert Map.take(directory.facts, [key, :total_count, :returned_count]) ==
               %{key => [], :total_count => 0, :returned_count => 0}

      if facet == "chapters" do
        assert directory.facts.volume_count == 0

        assert directory.facts.system_rules.chapter_numbering.seq_scope ==
                 "work_unique_positive_integer"
      else
        refute Map.has_key?(directory.facts, :system_rules)
        refute Map.has_key?(directory.facts, :volume_count)
      end

      assert directory.refs == []
      assert directory.versions == %{}
      assert directory.next_offset == nil
      assert directory.coverage.kind == "directory"
      assert directory.coverage.total_items == 0
      assert directory.coverage.returned_items == 0
      refute directory.summary =~ "{"
    end
  end

  test "R08 P1/P2 章节目录按需供应权威章号规则与单卷边界，正文零命中与共同语义限定推断" do
    {:ok, work} = WorkService.create(%{"title" => "章号与检索边界"})
    volume = Repo.insert!(Volume.changeset(%Volume{}, %{work_id: work.id, title: "第一卷", seq: 1}))

    for {seq, title} <- [{1, "第01章：灯楼夜账"}, {3, "第03章：井底回声"}] do
      chapter =
        Repo.insert!(
          Chapter.changeset(%Chapter{}, %{
            work_id: work.id,
            volume_id: volume.id,
            title: title,
            seq: seq
          })
        )

      scene =
        Repo.insert!(
          Scene.changeset(%Scene{}, %{
            work_id: work.id,
            chapter_id: chapter.id,
            title: "场",
            seq: 1
          })
        )

      insert_draft(work.id, scene.id, "顾青挑亮灯芯，收起账册。", AdoptionStatus.accepted())
    end

    assert {:ok, directory} = ExplorationService.run(work.id, "archive_read", "chapters")
    projected_dir = ExplorationService.request_observation(directory)

    assert projected_dir.content.facts.volume_count == 1
    refute Map.has_key?(projected_dir.coverage, :volume_count)
    refute Map.has_key?(projected_dir.coverage, :chapter_numbering)

    assert projected_dir.content.facts.system_rules.chapter_numbering == %{
             identity_field: "ref",
             display_number_source: "seq",
             seq_scope: "work_unique_positive_integer",
             volume_resets_seq: false,
             contiguous_required: false,
             title_prefix_role: "display_only"
           }

    assert projected_dir.coverage.coverage_note =~ "不代表对象详情、正文"
    refute projected_dir.coverage.coverage_note =~ "系统章号规则"
    assert Enum.map(projected_dir.content.facts.chapters, & &1.seq) == [1, 3]

    # Independently exercise the actual domain and storage constraints across volumes.
    second = Repo.insert!(Volume.changeset(%Volume{}, %{work_id: work.id, title: "第二卷", seq: 2}))
    old_title = "第01章：旧编号"

    second_chapter =
      Repo.insert!(
        Chapter.changeset(%Chapter{}, %{
          work_id: work.id,
          volume_id: second.id,
          title: old_title,
          seq: 5
        })
      )

    assert {:error, changeset} =
             Repo.insert(
               Chapter.changeset(%Chapter{}, %{
                 work_id: work.id,
                 volume_id: second.id,
                 title: "重复章号",
                 seq: 1
               })
             )

    assert Keyword.has_key?(changeset.errors, :seq)

    assert {:ok, multi} = ExplorationService.run(work.id, "archive_read", "chapters")
    facts = ExplorationService.request_observation(multi).content.facts
    assert facts.volume_count == 2
    assert Enum.map(facts.chapters, & &1.seq) == [1, 3, 5]
    assert facts.system_rules == projected_dir.content.facts.system_rules
    assert facts.chapters |> List.last() |> Map.fetch!(:ref) == "chapter:#{second_chapter.id}"
    assert NovelApplication.ChapterDisplay.display_title(second_chapter) == "第5章：旧编号"
    assert Repo.get!(Chapter, second_chapter.id).title == old_title

    # A persisted historical title is not an authoritative alias for its old number.
    assert {:ok, conflict} = ExplorationService.run(work.id, "chapter_read", old_title)
    assert conflict.outcome == :target_not_found
    assert conflict.refs == []
    assert {:ok, current} = ExplorationService.run(work.id, "chapter_read", "第5章：旧编号")
    assert current.chapter_ref == "chapter:#{second_chapter.id}"
    assert {:ok, by_ref} = ExplorationService.run(work.id, "chapter_read", current.chapter_ref)
    assert by_ref.chapter_ref == current.chapter_ref

    # Actual archive read -> canonical tool-result -> prepared judgment -> all three wires.
    input = %{
      author_text: "解释当前作品的编号规则。",
      source_input_ref: "turn:r08-numbering-read",
      scope: %{work_id: work.id, facts: %{}, coverage: %{}, context: %{}},
      options: [plan_run: %{run_id: "run:r08-numbering-read", work_id: work.id}]
    }

    {:ok, transcript} = JudgmentProtocol.transcript_for_production(input)

    transcript =
      transcript
      |> AuthoringTranscript.append_assistant("", [
        RequestIR.tool_call_block(
          "judgment_decision",
          %{
            action: "explore",
            explore_request: %{tool: "archive_read", query: "chapters"}
          },
          "numbering-read"
        )
      ])
      |> JudgmentProtocol.observation_transcript(
        %{tool_call_id: "numbering-read"},
        Map.put(multi, :observation_ref, "observation:r08-numbering-read")
      )

    request = JudgmentProtocol.request_for_production(Map.put(input, :transcript, transcript))
    assert [leaf] = RequestIR.visible_observations(request)
    assert leaf.content["facts"]["volume_count"] == 2

    assert leaf.content["facts"]["system_rules"]["chapter_numbering"]["seq_scope"] ==
             "work_unique_positive_integer"

    assert leaf.coverage["work_id"] == work.id
    refute Map.has_key?(leaf.coverage, "chapter_numbering")

    for target <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, wire} = Projection.project(request, target)
      bytes = Jason.encode!(wire)
      assert bytes =~ "work_unique_positive_integer"
      assert length(String.split(bytes, "work_unique_positive_integer")) == 2
      refute bytes =~ "系统章号规则："
    end

    assert {:ok, %{next_chapter_seq: 6}} =
             work.id
             |> NovelApplication.ReadingProjectionService.toc()
             |> NovelDomain.VolumeScope.from_toc()

    # Scope/coverage is not a statement about why the author chose a structure.
    assert NovelCommon.AuthoringSemantics.shared_rules() =~ "未记录作者动机"

    assert {:ok, miss} = ExplorationService.run(work.id, "prose_search", "陆晨")
    projected_miss = ExplorationService.request_observation(miss)
    assert projected_miss.coverage.coverage_note =~ "未通读相关章节正文前"
    assert projected_miss.coverage.coverage_note =~ "无戏份"

    assert NovelCommon.AuthoringSemantics.shared_rules() =~ "不得把字面检索零命中延伸为人物未出场、无戏份"
  end

  @tag :r05_exploration
  test "章细纲缺席时单行方向、使命和卷蓝图仍是真实独立材料，不伪造计划读取" do
    {:ok, work} = WorkService.create(%{title: "材料身份"})
    %{volume: volume, chapter: chapter, scene: scene} = insert_structure(work.id)
    outline = "顾青收起账册，保留井底悬念。"

    mission = %{
      "mission_id" => "cm_material_identity",
      "statement" => "留下账册异常。",
      "must_advance" => [%{"text" => "账册异常"}],
      "must_avoid" => [],
      "status" => "AUTHOR_EDITED",
      "source" => "author"
    }

    chapter =
      chapter
      |> Ecto.Changeset.change(summary: outline, plan_direction: %{"chapter_mission" => mission})
      |> Repo.update!()

    volume
    |> Ecto.Changeset.change(blueprint: %{"goal_conflict" => "查清矿脉异常"})
    |> Repo.update!()

    insert_draft(work.id, scene.id, outline, AdoptionStatus.accepted())
    ref = "chapter:#{chapter.id}"
    volume_ref = "volume:#{volume.id}"
    assert {:ok, preview} = ExplorationService.run(work.id, "chapter_read", ref)

    assert preview.coverage.chapter_plan == %{
             status: "unavailable",
             read_query: Jason.encode!(%{facet: "chapters", ref: ref, offset: 0})
           }

    assert preview.summary =~ "【计划】（本章尚无结构化章细纲）"
    assert preview.summary =~ "【章设计方向】#{outline}"
    assert preview.summary =~ "【本章使命】留下账册异常。（作者改写）"
    assert preview.summary =~ "【卷蓝图】"
    assert preview.coverage.chapter_outline_direction.source_ref == ref
    assert preview.coverage.chapter_outline_direction.returned_graphemes == String.length(outline)
    assert preview.coverage.chapter_mission.source_ref == ref
    assert preview.coverage.volume_blueprint.source_ref == volume_ref
    assert volume_ref in preview.refs
    assert preview.coverage.chapter_summary.status == "unavailable"

    query = Jason.encode!(%{facet: "chapters", ref: ref, offset: 0})
    assert {:ok, archive} = ExplorationService.run(work.id, "archive_read", query)
    [design_line | _] = String.split(archive.summary, "\n")
    assert "【章设计材料】" <> encoded = design_line

    assert %{
             "chapter_plan" => nil,
             "chapter_outline_direction" => ^outline,
             "chapter_mission" => %{"statement" => "留下账册异常。"}
           } = Jason.decode!(encoded)

    # Real read -> canonical observation -> prepared judgment -> each provider wire.
    request = material_identity_request(work.id, ref, preview)
    assert [leaf] = RequestIR.visible_observations(request)
    assert leaf.coverage["chapter_plan"]["status"] == "unavailable"
    assert leaf.coverage["chapter_outline_direction"]["source_ref"] == ref
    assert leaf.coverage["volume_blueprint"]["source_ref"] == volume_ref

    materials = AuthoringReadMaterials.from_request(request)
    assert chapter_material = Enum.find(materials, &(&1.ref == ref))
    assert chapter_material.basis_label =~ "章设计方向预览"
    assert chapter_material.basis_label =~ "本章使命预览"
    refute chapter_material.basis_label =~ "章计划预览"
    assert volume_material = Enum.find(materials, &(&1.ref == volume_ref))
    assert volume_material.basis_label =~ "卷蓝图预览"

    for target <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, wire} = Projection.project(request, target)
      bytes = Jason.encode!(wire)
      assert bytes =~ "chapter_outline_direction"
      assert bytes =~ "【章设计方向】"
      assert bytes =~ "【计划】（本章尚无结构化章细纲）"
      assert bytes =~ "【本章使命】"
      assert bytes =~ "【卷蓝图】"
    end

    chapter
    |> Ecto.Changeset.change(
      plan_direction: %{"plot_progress" => "确认账册异常", "chapter_mission" => mission}
    )
    |> Repo.update!()

    assert {:ok, structured} = ExplorationService.run(work.id, "chapter_read", ref)
    assert structured.coverage.chapter_plan.status == "partial"
    assert structured.coverage.chapter_outline_direction.status == "not_read"

    assert ObservationQualification.coverage(work.id, [leaf]) ==
             %{"observation:r08-material-identity" => %{"status" => "stale"}}

    assert structured.summary =~ "【计划】情节推进：确认账册异常"
    refute structured.summary =~ "【章设计方向】"
    assert structured.coverage.chapter_mission.source_ref == ref
    assert structured.coverage.volume_blueprint.source_ref == volume_ref
  end

  # The same actual producer is used for every provider projection.
  defp material_identity_request(work_id, ref, observation) do
    input = %{
      author_text: "讨论本章现有设计材料，不改稿。",
      source_input_ref: "turn:r08-material-identity",
      scope: %{work_id: work_id, facts: %{}, coverage: %{}, context: %{}},
      options: [plan_run: %{run_id: "run:r08-material-identity", work_id: work_id}]
    }

    {:ok, transcript} = JudgmentProtocol.transcript_for_production(input)

    transcript =
      transcript
      |> AuthoringTranscript.append_assistant("", [
        RequestIR.tool_call_block(
          "judgment_decision",
          %{action: "explore", explore_request: %{tool: observation.tool, query: ref}},
          "material-identity-read"
        )
      ])
      |> JudgmentProtocol.observation_transcript(
        %{tool_call_id: "material-identity-read"},
        Map.put(observation, :observation_ref, "observation:r08-material-identity")
      )

    JudgmentProtocol.request_for_production(Map.put(input, :transcript, transcript))
  end

  @tag :r05_exploration
  test "章节完整设计与accepted摘要经同档案详情逐页可达，预览不授全文资格" do
    {:ok, work} = WorkService.create(%{title: "完整章节设计"})
    %{volume: volume, chapter: chapter, scene: scene} = insert_structure(work.id)
    plan = String.duplicate("逆雨", 3_600) <> "章计划最后一页独有句"
    summary_text = String.duplicate("旧事", 3_500) <> "摘要最后一页独有句"
    chapter |> Ecto.Changeset.change(plan_direction: %{"plot_progress" => plan}) |> Repo.update!()
    volume |> Ecto.Changeset.change(blueprint: %{"goal_conflict" => "当前卷蓝图原文"}) |> Repo.update!()
    insert_draft(work.id, scene.id, "正文只由正文工具读取", AdoptionStatus.accepted())

    accepted =
      Repo.insert!(%NovelPersistence.Schemas.ChapterSummary{
        work_id: work.id,
        chapter_id: chapter.id,
        status: AdoptionStatus.accepted(),
        summary_text: summary_text,
        source_ref: "real-summary-source"
      })

    Repo.insert!(%NovelPersistence.Schemas.ChapterSummary{
      work_id: work.id,
      chapter_id: chapter.id,
      status: AdoptionStatus.tentative(),
      summary_text: "待采纳摘要不得当当前摘要"
    })

    ref = "chapter:#{chapter.id}"
    query = Jason.encode!(%{facet: "chapters", ref: ref, offset: 0})
    pages = material_pages(work.id, "chapters", ref)
    text = Enum.map_join(pages, & &1.summary)
    assert length(pages) >= 3
    assert text =~ plan
    assert text =~ summary_text
    assert text =~ "当前卷蓝图原文"
    refute text =~ "待采纳摘要不得当当前摘要"
    refute text =~ "正文只由正文工具读取"
    assert hd(pages).coverage.kind == "detail"
    assert hd(pages).coverage.ref == ref
    assert hd(pages).next_offset == 6_000
    refute "chapter_summary:#{accepted.id}" in hd(pages).refs
    refs = pages |> Enum.flat_map(& &1.refs) |> Enum.uniq()

    assert Enum.sort(refs) ==
             Enum.sort([ref, "volume:#{volume.id}", "chapter_summary:#{accepted.id}"])

    assert Enum.all?(pages, &(&1.versions == %{}))
    assert List.last(pages).next_offset == nil

    assert {:ok, preview} =
             ExplorationService.run(
               work.id,
               "chapter_read",
               Jason.encode!(%{chapter_ref: ref, offset: 0})
             )

    assert preview.coverage.chapter_plan.status == "partial"
    assert preview.coverage.chapter_summary.status == "partial"
    assert Jason.decode!(preview.coverage.chapter_plan.read_query) == Jason.decode!(query)
    assert preview.coverage.chapter_plan.returned_graphemes <= 500
    assert preview.coverage.volume_blueprint.status == "not_read"
    refute Map.has_key?(preview.coverage.volume_blueprint, :source_ref)
    refute "volume:#{volume.id}" in preview.refs
    refute preview.summary =~ "当前卷蓝图原文"
    assert Jason.decode!(preview.coverage.chapter_summary.read_query) == Jason.decode!(query)
    refute preview.summary =~ "章计划最后一页独有句"
    refute preview.summary =~ "摘要最后一页独有句"
    assert preview.omissions != []

    for omission <- preview.omissions do
      refute omission =~ ref
      refute omission =~ "archive_read"
      refute omission =~ "{"
    end
  end

  @tag :r05_exploration
  test "章节设计详情拒绝跨作品与混合坐标，无accepted摘要不读取tentative替代" do
    {:ok, work} = WorkService.create(%{title: "当前设计"})
    {:ok, other} = WorkService.create(%{title: "其他设计"})
    %{chapter: chapter} = insert_structure(work.id)
    %{chapter: foreign} = insert_structure(other.id)

    Repo.insert!(%NovelPersistence.Schemas.ChapterSummary{
      work_id: work.id,
      chapter_id: chapter.id,
      status: AdoptionStatus.tentative(),
      summary_text: "禁止偷用的候选摘要"
    })

    assert {:ok, current} =
             ExplorationService.run(
               work.id,
               "archive_read",
               Jason.encode!(%{facet: "chapters", ref: "chapter:#{chapter.id}", offset: 0})
             )

    refute current.summary =~ "禁止偷用的候选摘要"
    refute Enum.any?(current.refs, &String.starts_with?(&1, "chapter_summary:"))
    assert current.coverage.chapter_prose == "not_read"

    assert {:error, :chapter_not_found} =
             ExplorationService.run(
               work.id,
               "archive_read",
               Jason.encode!(%{facet: "chapters", ref: "chapter:#{foreign.id}", offset: 0})
             )

    assert {:error, :invalid_archive_query} =
             ExplorationService.run(
               work.id,
               "archive_read",
               Jason.encode!(%{
                 facet: "chapters",
                 ref: "chapter:#{chapter.id}",
                 offset: 0,
                 work_id: other.id
               })
             )
  end

  @tag :r05_exploration
  test "风格规则和作者偏好分页只绑定页内真实记忆条目及版本" do
    {:ok, work} = WorkService.create(%{title: "真实风格来源"})

    one =
      insert_memory(
        work.id,
        MemoryType.author_preference(),
        String.duplicate("甲", 6_100) <> "偏好尾甲",
        []
      )

    two =
      insert_memory(
        work.id,
        MemoryType.author_preference(),
        String.duplicate("乙", 6_300) <> "偏好尾乙",
        []
      )

    one
    |> Ecto.Changeset.change(version: 7, updated_at: ~U[2025-01-01 00:00:00.000000Z])
    |> Repo.update!()

    two
    |> Ecto.Changeset.change(version: 9, updated_at: ~U[2026-01-01 00:00:00.000000Z])
    |> Repo.update!()

    pages = material_pages(work.id, "preferences", nil)
    expected_versions = %{"memory:#{one.id}" => 7, "memory:#{two.id}" => 9}
    text = Enum.map_join(pages, & &1.summary)
    assert text =~ one.content
    assert text =~ two.content
    assert hd(pages).refs == ["memory:#{two.id}"]
    assert hd(pages).versions == %{"memory:#{two.id}" => 9}
    assert List.last(pages).refs == ["memory:#{one.id}"]
    assert List.last(pages).versions == %{"memory:#{one.id}" => 7}

    for page <- pages do
      assert Enum.sort(Map.keys(page.versions)) == Enum.sort(page.refs)
      assert page.versions == Map.take(expected_versions, page.refs)
      assert page.coverage.total_matching_items == 2
      assert page.coverage.memory_selection.type_in == ["AUTHOR_PREFERENCE"]
      assert Enum.map(page.coverage.sources, & &1.ref) == page.refs

      for range <- page.coverage.sources do
        assert range.offset >= 0
        assert range.returned_graphemes > 0
        assert range.offset + range.returned_graphemes <= range.total_graphemes
      end

      assert page.outcome == :partial
      refute "archive:preferences" in page.refs
      assert String.length(page.summary) <= 6_000
    end

    rule = insert_memory(work.id, MemoryType.style_rule(), "：作者确认的短句风格：", [])
    assert {:ok, rules} = ExplorationService.run(work.id, "archive_read", "rules")
    assert rules.refs == ["memory:#{rule.id}"]
    assert rules.versions == %{"memory:#{rule.id}" => 1}
    assert rules.summary == "：作者确认的短句风格："
  end

  defp material_pages(work_id, facet, ref, offset \\ 0, remaining \\ 10) when remaining > 0 do
    selector = %{facet: facet, offset: offset}
    selector = if ref, do: Map.put(selector, :ref, ref), else: selector
    assert {:ok, page} = ExplorationService.run(work_id, "archive_read", Jason.encode!(selector))

    case page.next_offset do
      nil ->
        [page]

      next when is_integer(next) and next > offset ->
        [page | material_pages(work_id, facet, ref, next, remaining - 1)]
    end
  end

  defp directory_pages(work_id, offset \\ 0, remaining \\ 10) when remaining > 0 do
    query = Jason.encode!(%{facet: "characters", offset: offset})
    assert {:ok, page} = ExplorationService.run(work_id, "archive_read", query)

    case page.next_offset do
      nil ->
        [page]

      next when is_integer(next) and next > offset ->
        [page | directory_pages(work_id, next, remaining - 1)]
    end
  end

  defp canonical_observation(raw) do
    %{messages: [%{blocks: [leaf]}]} =
      NovelApplication.JudgmentProtocol.observation_transcript(
        %{messages: [], observation_refs: []},
        %{tool_call_id: "archive-read"},
        raw
      )

    leaf
  end

  defp profile_character(work_id, name, summary) do
    Repo.insert!(%Character{
      work_id: work_id,
      name: name,
      summary: summary,
      aliases: ["旧称"],
      role: "调查员",
      narrative_role: "ENSEMBLE_POV",
      status: AdoptionStatus.accepted()
    })
  end

  defp archive_query(ref, offset),
    do: Jason.encode!(%{facet: "characters", ref: ref, offset: offset})

  defp archive_pages(work_id, ref, offset \\ 0, remaining \\ 10) when remaining > 0 do
    assert {:ok, page} =
             ExplorationService.run(work_id, "archive_read", archive_query(ref, offset))

    assert page.refs == [ref]

    case page.next_offset do
      nil ->
        [page]

      next when is_integer(next) and next > offset ->
        [page | archive_pages(work_id, ref, next, remaining - 1)]
    end
  end

  defp insert_character(work_id, name, status) do
    %Character{}
    |> Character.changeset(%{work_id: work_id, name: name, status: status})
    |> Repo.insert!()
  end

  defp insert_memory(work_id, type, content, tags, recallable \\ true) do
    %MemoryItem{}
    |> MemoryItem.changeset(%{
      id: Ecto.UUID.generate(),
      work_id: work_id,
      content: content,
      type: type,
      scope: "WORK",
      status: MemoryStatus.confirmed(),
      source_type: MemorySourceType.author_confirmed(),
      tags: tags,
      recallable: recallable
    })
    |> Repo.insert!()
  end

  defp insert_structure(work_id) do
    volume =
      %Volume{}
      |> Volume.changeset(%{work_id: work_id, title: "第一卷", seq: 1})
      |> Repo.insert!()

    chapter =
      %Chapter{}
      |> Chapter.changeset(%{work_id: work_id, volume_id: volume.id, title: "第一章", seq: 1})
      |> Repo.insert!()

    scene =
      %Scene{}
      |> Scene.changeset(%{work_id: work_id, chapter_id: chapter.id, title: "第一场", seq: 1})
      |> Repo.insert!()

    %{volume: volume, chapter: chapter, scene: scene}
  end

  defp insert_draft(work_id, scene_id, content, status) do
    %Draft{}
    |> Draft.changeset(%{work_id: work_id, scene_id: scene_id, content: content, status: status})
    |> Repo.insert!()
  end
end

defmodule NovelPersistence.ReadingProjectionRepoTest do
  use NovelPersistence.DataCase, async: false

  alias NovelFoundation.Enums.AdoptionStatus
  alias NovelFoundation.Enums.StructureStatus
  alias NovelPersistence.AdoptionRepository
  alias NovelPersistence.ChapterSummaryRepo
  alias NovelPersistence.FactInventoryMaterialRepo
  alias NovelPersistence.MemoryRecallRepo
  alias NovelPersistence.ProseSearchRepo
  alias NovelPersistence.ReadingProjectionRepo
  alias NovelPersistence.Schemas.Chapter
  alias NovelPersistence.Schemas.ChapterSummary
  alias NovelPersistence.Schemas.Draft
  alias NovelPersistence.Schemas.Scene
  alias NovelPersistence.Schemas.Volume

  describe "toc/1" do
    test "empty work returns no mock volumes" do
      assert %{work_id: "not-a-uuid", volumes: []} = ReadingProjectionRepo.toc("not-a-uuid")
      assert %{volumes: []} = ReadingProjectionRepo.toc(Ecto.UUID.generate())
    end

    test "TOC 按已采纳卷/章结构展示；未采纳内容既不计字数也不进正文，跨作品不串" do
      work_id = Ecto.UUID.generate()
      other_work_id = Ecto.UUID.generate()

      %{chapter: accepted_chapter} =
        insert_reading_chain(work_id, "第一卷：起源", "第一章：苏醒", "醒来。", :accepted)

      # 结构里的章即使只有未采纳草稿，也按结构出现在目录（SC-AU08-B2 空章），
      # 但未采纳内容不计字数（AU08-I2）。
      %{chapter: tentative_chapter} =
        insert_reading_chain(work_id, "第二卷：草稿", "第二章：未采纳", "不能出现", :tentative)

      insert_reading_chain(other_work_id, "串线卷", "串线章", "不能串作品", :accepted)

      toc = ReadingProjectionRepo.toc(work_id)
      assert toc.work_id == work_id
      # 只统计已采纳正文「醒来」2 字；未采纳草稿不计。
      assert toc.total_word_count == 2

      chapters = Enum.flat_map(toc.volumes, & &1.chapters)
      titles = Enum.map(chapters, & &1.title)
      assert "第一章：苏醒" in titles
      assert "第二章：未采纳" in titles
      # 跨作品隔离。
      refute "串线章" in titles

      accepted = Enum.find(chapters, &(&1.title == "第一章：苏醒"))
      assert accepted.id == accepted_chapter.id
      assert accepted.word_count == 2

      empty = Enum.find(chapters, &(&1.title == "第二章：未采纳"))
      assert empty.word_count == 0
      assert empty.audit_status == :empty

      # 未采纳内容不进正文。
      assert {:ok, %{scenes: scenes}} =
               ReadingProjectionRepo.chapter_content(tentative_chapter.id, work_id)

      refute scenes |> Enum.map_join("", & &1.content) =~ "不能出现"
    end

    test "P1 audit 带重复段落/重复章与缺章率（checkpoint B/C）" do
      work_id = Ecto.UUID.generate()

      %{chapter: c1} =
        insert_reading_chain(work_id, "第一卷", "第一章", "共有段落A。\n\n共有段落B。", :accepted)

      %{chapter: c2} =
        insert_reading_chain(work_id, "第二卷", "第二章", "共有段落A。\n\n共有段落B。", :accepted)

      %{chapter: c3} =
        insert_reading_chain(work_id, "第三卷", "第三章", "未采纳内容", :tentative)

      toc = ReadingProjectionRepo.toc(work_id)
      audit = toc.audit

      assert audit.duplicate_paragraph_count == 2
      assert audit.duplicate_chapter_count == 1
      assert [pair] = audit.duplicate_chapter_pairs
      assert Enum.sort(pair.chapter_ids) == Enum.sort([c1.id, c2.id])

      assert audit.planned_chapter_count == 3
      assert audit.missing_chapter_count == 1
      assert audit.missing_chapter_seqs == [c3.seq]
      assert_in_delta audit.missing_chapter_rate, 1 / 3, 0.0001
      assert audit.missing_not_applicable == false
    end

    test "TOC 顶层带工作级规划使命（WR01c）；无使命时诚实为 nil" do
      {:ok, work} = NovelPersistence.WorkRepo.create(%{title: "规划使命投影作品"})
      assert ReadingProjectionRepo.toc(work.id).planning_direction == nil

      {:ok, :stored, _} =
        NovelPersistence.PlanningMissionRepo.put_tentative(work.id, %{
          "mission_id" => "cm_toc",
          "statement" => "先给超期伏笔安排回收。",
          "must_advance" => [],
          "must_avoid" => []
        })

      toc = ReadingProjectionRepo.toc(work.id)
      assert toc.planning_direction["planning_mission"]["statement"] == "先给超期伏笔安排回收。"
      assert toc.planning_direction["planning_mission"]["status"] == "TENTATIVE"
    end

    test "total_word_count 只统计已采纳正文且排除标点空白" do
      work_id = Ecto.UUID.generate()

      # 已采纳：有效字数 = 「他终于醒来」5 字（逗号、句号不计）
      %{chapter: chapter, scene: scene} =
        insert_reading_chain(work_id, "第一卷", "第一章", "他，终于醒来。", :accepted)

      # 同章第二场，再采纳一段：有效字数 = 「世界安静」4 字
      second_scene = insert_scene(work_id, chapter.id, "第二场", 2)
      insert_draft(work_id, second_scene.id, "世界  安静\n", AdoptionStatus.accepted(), 1)

      # 未采纳草稿不计入字数事实
      third_scene = insert_scene(work_id, chapter.id, "第三场", 3)
      insert_draft(work_id, third_scene.id, "这段不该被统计", AdoptionStatus.tentative(), 1)

      # 同场更高 revision 的已采纳草稿应覆盖旧版本（取最新，不重复累加）
      insert_draft(work_id, scene.id, "他终于慢慢醒来过来", AdoptionStatus.accepted(), 2)

      assert %{
               total_word_count: total,
               volumes: [%{chapters: [%{word_count: chapter_words}]}]
             } = ReadingProjectionRepo.toc(work_id)

      # 第一场最新版「他终于慢慢醒来过来」9 字 + 第二场「世界安静」4 字 = 13
      assert chapter_words == 13
      assert total == 13
    end
  end

  # B11A CP1（VS-00J §4）：TOC 卷节点暴露卷级蓝图；无蓝图卷 blueprint=nil，
  # 章归属/字数/目录结构不变（I-VOL-4 退化等价）。
  describe "toc/1 卷级蓝图暴露 (B11A CP1)" do
    test "有蓝图的卷节点带 string-keyed map；无蓝图卷为 nil 且其余字段不变" do
      work_id = Ecto.UUID.generate()

      %{volume: legacy_volume, chapter: legacy_chapter} =
        insert_reading_chain(work_id, "第一卷", "第一章", "醒来。", :accepted)

      blueprint = %{
        "goal_conflict" => "夺回矿脉",
        "arc_stage" => "由忍到争",
        "status" => "CONFIRMED",
        "source_ref" => "artifact:as-bp-1"
      }

      blueprint_volume =
        %Volume{}
        |> Volume.changeset(%{
          work_id: work_id,
          title: "第二卷·裂变",
          seq: 2,
          status: StructureStatus.planned(),
          blueprint: blueprint
        })
        |> Repo.insert!()

      insert_chapter(work_id, blueprint_volume.id, "第二章", 2)

      assert %{volumes: [vol1, vol2], total_word_count: total} =
               ReadingProjectionRepo.toc(work_id)

      # 无蓝图卷：blueprint 键为 nil，其余字段与蓝图引入前形状一致。
      assert vol1.id == legacy_volume.id
      assert vol1.title == "第一卷"
      assert vol1.seq == 1
      assert vol1.blueprint == nil
      assert Enum.map(vol1.chapters, & &1.id) == [legacy_chapter.id]

      assert Map.delete(vol1, :blueprint) == %{
               id: legacy_volume.id,
               title: "第一卷",
               seq: 1,
               chapters: vol1.chapters
             }

      # 有蓝图卷：string-keyed map 原样暴露（前端只读消费），设计态不改章事实。
      assert vol2.id == blueprint_volume.id
      assert vol2.blueprint == blueprint
      assert Enum.map(vol2.chapters, &{&1.title, &1.word_count}) == [{"第二章", 0}]
      assert total == 2
    end
  end

  describe "toc/1 字数审计（P1）" do
    test "空作品 audit 为空且不达标" do
      assert %{audit: audit} = ReadingProjectionRepo.toc(Ecto.UUID.generate())
      assert audit.stage == :p1
      assert audit.min_chapter_words == 1_000
      assert audit.total_target == 100_000
      assert audit.chapter_count == 0
      assert audit.total_word_count == 0
      assert audit.meets_threshold == false
    end

    test "短章被标记 audit_status :short 并计入 work audit" do
      work_id = Ecto.UUID.generate()
      insert_reading_chain(work_id, "第一卷", "第一章", "他终于醒来", :accepted)

      assert %{
               audit: %{
                 stage: :p1,
                 chapter_count: 1,
                 short_chapter_count: 1,
                 ok_chapter_count: 0,
                 empty_chapter_count: 0,
                 meets_threshold: false
               },
               volumes: [%{chapters: [%{word_count: 5, audit_status: :short}]}]
             } = ReadingProjectionRepo.toc(work_id)
    end

    test "纯标点空白的已采纳内容为空章 audit_status :empty" do
      work_id = Ecto.UUID.generate()
      insert_reading_chain(work_id, "第一卷", "第一章", "，。！？ ……", :accepted)

      assert %{
               audit: %{empty_chapter_count: 1, short_chapter_count: 0},
               volumes: [%{chapters: [%{word_count: 0, audit_status: :empty}]}]
             } = ReadingProjectionRepo.toc(work_id)
    end
  end

  describe "chapter_content/2" do
    test "returns ordered scenes with latest accepted draft content" do
      work_id = Ecto.UUID.generate()

      %{chapter: chapter, scene: scene} =
        insert_reading_chain(work_id, "第一卷", "第一章", "旧版正文", :accepted)

      insert_draft(work_id, scene.id, "新版正文", AdoptionStatus.accepted(), 2)
      second_scene = insert_scene(work_id, chapter.id, "第二场", 2)
      insert_draft(work_id, second_scene.id, "第二场正文", AdoptionStatus.accepted(), 1)

      assert {:ok,
              %{
                id: chapter_id,
                title: "第一章",
                word_count: 9,
                scenes: [
                  %{title: "第一场", content: "新版正文"},
                  %{title: "第二场", content: "第二场正文"}
                ]
              }} = ReadingProjectionRepo.chapter_content(chapter.id, work_id)

      assert chapter_id == chapter.id
    end

    test "rejects cross-work chapter reads" do
      work_id = Ecto.UUID.generate()
      other_work_id = Ecto.UUID.generate()
      %{chapter: chapter} = insert_reading_chain(work_id, "第一卷", "第一章", "正文", :accepted)

      assert {:error, :not_found} =
               ReadingProjectionRepo.chapter_content(chapter.id, other_work_id)
    end
  end

  test "execution material shares canonical accepted bytes and revisions; true empty differs from missing" do
    work_id = Ecto.UUID.generate()
    %{chapter: chapter, draft: first} = insert_reading_chain(work_id, "卷", "章", "甲。", :accepted)
    scene = insert_scene(work_id, chapter.id, "第二场", 2)
    second = insert_draft(work_id, scene.id, "乙。", AdoptionStatus.accepted(), 1)
    empty = insert_chapter(work_id, chapter.volume_id, "空章", 2)
    ref = "chapter:#{chapter.id}"
    assert {:ok, material} = ReadingProjectionRepo.accepted_chapter_material(work_id, ref)
    assert material.text == "甲。\n\n乙。"
    assert material.work_id == work_id
    assert material.chapter_ref == ref

    assert material.spans == [
             {0, 6, {"draft:#{first.id}", first.revision}},
             {8, 14, {"draft:#{second.id}", second.revision}}
           ]

    next = insert_draft(work_id, scene.id, "乙。", AdoptionStatus.accepted(), 2)
    assert {:ok, changed} = ReadingProjectionRepo.accepted_chapter_material(work_id, ref)
    assert changed.text == material.text
    assert next.revision > second.revision
    assert List.last(changed.spans) == {8, 14, {"draft:#{next.id}", next.revision}}

    assert {:ok, %{text: "", spans: []}} =
             ReadingProjectionRepo.accepted_chapter_material(work_id, "chapter:#{empty.id}")

    assert {:error, :not_found} =
             ReadingProjectionRepo.accepted_chapter_material(Ecto.UUID.generate(), ref)

    assert {:error, _} =
             ReadingProjectionRepo.accepted_chapter_material(
               work_id,
               "chapter:#{Ecto.UUID.generate()}"
             )

    assert Enum.map(ReadingProjectionRepo.chapter_directory(work_id), & &1.id) == [
             chapter.id,
             empty.id
           ]
  end

  test "edited accepted is current canon across reading, search, facts and revision qualification" do
    work_id = Ecto.UUID.generate()

    %{chapter: chapter, scene: scene, draft: old} =
      insert_reading_chain(work_id, "卷", "章", "旧版线索", :accepted)

    old = old |> Draft.supersede_changeset() |> Repo.update!()
    body = "新版灯焰"

    current =
      insert_draft(work_id, scene.id, body, AdoptionStatus.edited_accepted(), old.revision + 1)

    insert_draft(work_id, scene.id, "未采纳线索", AdoptionStatus.tentative(), current.revision + 1)
    ref = "chapter:#{chapter.id}"
    draft_ref = "draft:#{current.id}"
    version_ref = "#{draft_ref}:#{current.revision}"

    assert ReadingProjectionRepo.accepted_chapter_prose(work_id, ref) == body

    assert {:ok, %{scenes: [view]}} = ReadingProjectionRepo.chapter_content(chapter.id, work_id)
    assert view.draft_version == {draft_ref, current.revision}

    assert view.draft_version_facts == %{
             scene_seq: scene.seq,
             status: AdoptionStatus.edited_accepted(),
             superseded_draft_count: 1,
             revision_kind: "optimistic_lock_token",
             author_version_ordinal: nil
           }

    assert view.content == body
    refute inspect(view) =~ "旧版线索"
    refute inspect(view) =~ "未采纳线索"

    assert {:ok, %{text: ^body, spans: [{0, 12, {^draft_ref, revision}}]}} =
             ReadingProjectionRepo.accepted_chapter_material(work_id, ref)

    assert revision == current.revision
    assert ReadingProjectionRepo.toc(work_id).total_word_count == 4

    assert %{
             word_count: 4,
             char_count: 4,
             accepted_draft_count: 1,
             current_draft_refs: [^version_ref],
             superseded_draft_count: 1
           } =
             ReadingProjectionRepo.chapter_facts(work_id)[chapter.id]

    assert {:ok, %{hits: [%{chapter_id: id}]}} = ProseSearchRepo.search(work_id, "新版灯焰")
    assert id == chapter.id
    assert {:ok, %{hits: []}} = ProseSearchRepo.search(work_id, "旧版线索")
    assert {:ok, %{hits: []}} = ProseSearchRepo.search(work_id, "未采纳线索")

    assert AdoptionRepository.has_accepted_chapter_identity?(work_id, ref)

    assert {:ok, %{scopes: [%{draft_ref: ^version_ref, content: ^body}]}} =
             AdoptionRepository.accepted_chapter_scopes(work_id, ref)

    assert {:ok, %{versions: %{^draft_ref => revision}}} =
             AdoptionRepository.canon_snapshot(work_id, {:chapter_prose, ref})

    assert revision == current.revision
    assert MemoryRecallRepo.current_chapter_position(work_id) == chapter.seq

    assert [%{chapter_id: id, prose_text: ^body}] =
             ChapterSummaryRepo.chapters_missing_summary(work_id)

    assert id == chapter.id
  end

  describe "accepted_chapter_prose/2" do
    test "concatenates accepted prose of all scenes for the matching chapter title" do
      work_id = Ecto.UUID.generate()

      %{chapter: chapter} =
        insert_reading_chain(work_id, "已采纳内容", "第01章：底层灵气账单", "第一场正文。", :accepted)

      second = insert_scene(work_id, chapter.id, "场景 2", 2)
      insert_draft(work_id, second.id, "第二场续写正文。", AdoptionStatus.accepted(), 1)
      # 末尾未写场不写分隔符、不参与拼接。
      insert_scene(work_id, chapter.id, "未写场", 3)

      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, "第01章：底层灵气账单") ==
               "第一场正文。\n\n第二场续写正文。"
    end

    test "returns empty string for unknown chapter title" do
      work_id = Ecto.UUID.generate()
      insert_reading_chain(work_id, "已采纳内容", "第01章", "正文", :accepted)
      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, "不存在的章") == ""
    end

    test "excludes tentative drafts from prior prose" do
      work_id = Ecto.UUID.generate()
      %{chapter: chapter} = insert_reading_chain(work_id, "已采纳内容", "第01章", "已采纳正文。", :accepted)
      pending = insert_scene(work_id, chapter.id, "场景 2", 2)
      insert_draft(work_id, pending.id, "未采纳不应出现", AdoptionStatus.tentative(), 1)

      prose = ReadingProjectionRepo.accepted_chapter_prose(work_id, "第01章")
      assert prose =~ "已采纳正文。"
      refute prose =~ "未采纳不应出现"
    end

    test "returns empty string for invalid work id" do
      assert ReadingProjectionRepo.accepted_chapter_prose("not-a-uuid", "第01章") == ""
    end
  end

  describe "FactInventoryMaterialRepo.read/1（D5 逐章混合）" do
    test "部分章缺摘要 → 该章回退正文而非整章丢弃" do
      # insert_reading_chain 的章 seq 恒 1，混合判定按 seq 对齐——此处用底层帮手给两章
      # 显式不同 seq。
      work_id = Ecto.UUID.generate()
      volume = insert_volume(work_id, "卷一", 1)
      ch1 = insert_chapter(work_id, volume.id, "第01章：有摘要", 1)
      scene1 = insert_scene(work_id, ch1.id, "场1", 1)

      insert_draft(
        work_id,
        scene1.id,
        "第一章正文。",
        AdoptionStatus.accepted(),
        1
      )

      ch2 = insert_chapter(work_id, volume.id, "第02章：无摘要", 2)
      scene2 = insert_scene(work_id, ch2.id, "场1", 1)

      insert_draft(
        work_id,
        scene2.id,
        "第二章正文。",
        AdoptionStatus.accepted(),
        1
      )

      {:ok, _} =
        %ChapterSummary{}
        |> ChapterSummary.changeset(%{
          work_id: work_id,
          chapter_id: to_string(ch1.id),
          status: "ACCEPTED",
          summary_text: "【情节推进】第一章摘要。"
        })
        |> Repo.insert()

      materials = FactInventoryMaterialRepo.read(work_id)
      assert length(materials) == 2
      assert Enum.find(materials, &(&1.title == "第01章：有摘要")).prose =~ "【情节推进】"
      assert Enum.find(materials, &(&1.title == "第02章：无摘要")).prose =~ "第二章正文"
    end
  end

  describe "FactInventoryMaterialRepo.read/1" do
    test "优先按章节顺序读取每章最新 ACCEPTED 摘要，排除旧摘要和正文原文" do
      work_id = Ecto.UUID.generate()
      volume = insert_volume(work_id, "第一卷", 1)
      chapter1 = insert_chapter(work_id, volume.id, "第一章", 1)
      chapter2 = insert_chapter(work_id, volume.id, "第二章", 2)
      scene1 = insert_scene(work_id, chapter1.id, "第一场", 1)
      scene2 = insert_scene(work_id, chapter2.id, "第一场", 1)
      insert_draft(work_id, scene1.id, "不应优先使用的长正文一", AdoptionStatus.accepted(), 1)
      insert_draft(work_id, scene2.id, "不应优先使用的长正文二", AdoptionStatus.accepted(), 1)

      insert_summary(work_id, chapter1.id, "第一章旧摘要", AdoptionStatus.accepted())
      insert_summary(work_id, chapter1.id, "第一章最新摘要", AdoptionStatus.accepted())
      insert_summary(work_id, chapter2.id, "第二章待定摘要", AdoptionStatus.tentative())
      insert_summary(work_id, chapter2.id, "第二章确认摘要", AdoptionStatus.accepted())

      assert [
               %{seq: 1, title: "第一章", prose: "第一章最新摘要"},
               %{seq: 2, title: "第二章", prose: "第二章确认摘要"}
             ] = FactInventoryMaterialRepo.read(work_id)
    end

    test "无 ACCEPTED 摘要时回退有限的已采纳正文，排除 tentative" do
      work_id = Ecto.UUID.generate()
      insert_reading_chain(work_id, "第一卷", "第一章", "已采纳正文", :accepted)
      insert_reading_chain(work_id, "第二卷", "第二章", "未采纳正文", :tentative)

      assert [%{title: "第一章", prose: "已采纳正文"}] =
               FactInventoryMaterialRepo.read(work_id)
    end
  end

  defp insert_reading_chain(work_id, volume_title, chapter_title, content, draft_state) do
    volume = insert_volume(work_id, volume_title, 1)

    # B25 CP3（I-CH-3）：seq 在 work 内唯一（不再随卷重启）——测试夹具按 max+1 分配。
    next_seq =
      (Chapter |> where([c], c.work_id == ^work_id) |> Repo.aggregate(:max, :seq) || 0) + 1

    chapter = insert_chapter(work_id, volume.id, chapter_title, next_seq)
    scene = insert_scene(work_id, chapter.id, "第一场", 1)

    status =
      case draft_state do
        :accepted -> AdoptionStatus.accepted()
        :tentative -> AdoptionStatus.tentative()
      end

    draft = insert_draft(work_id, scene.id, content, status, 1)

    %{volume: volume, chapter: chapter, scene: scene, draft: draft}
  end

  # B25（I-CH-1）：章节正文读取身份以 ref 为准；title 只在唯一命中时兼容。
  describe "B25 accepted_chapter_prose/2 章节身份" do
    test "ref 精确读同名章的各自正文，title 歧义返回空" do
      work_id = Ecto.UUID.generate()
      volume = insert_volume(work_id, "第一卷：起源", 1)
      first = insert_chapter(work_id, volume.id, "灰烬中的手印", 1)
      second = insert_chapter(work_id, volume.id, "灰烬中的手印", 2)
      unique = insert_chapter(work_id, volume.id, "唯一章", 3)

      seed_accepted_prose(work_id, first.id, "第一章正文。")
      seed_accepted_prose(work_id, second.id, "第二章正文。")
      seed_accepted_prose(work_id, unique.id, "唯一章正文。")

      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, "chapter:#{first.id}") ==
               "第一章正文。"

      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, "chapter:#{second.id}") ==
               "第二章正文。"

      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, "灰烬中的手印") == ""
      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, "唯一章") == "唯一章正文。"

      # 跨作品/坏 ref 诚实返回空。
      assert ReadingProjectionRepo.accepted_chapter_prose(
               Ecto.UUID.generate(),
               "chapter:#{first.id}"
             ) ==
               ""

      assert ReadingProjectionRepo.accepted_chapter_prose(work_id, "chapter:not-a-uuid") == ""
    end

    defp seed_accepted_prose(work_id, chapter_id, content) do
      scene = insert_scene(work_id, chapter_id, "场景 1", 1)
      insert_draft(work_id, scene.id, content, AdoptionStatus.accepted(), 1)
    end
  end

  defp insert_volume(work_id, title, seq) do
    %Volume{}
    |> Volume.changeset(%{work_id: work_id, title: title, seq: seq})
    |> Repo.insert!()
  end

  defp insert_chapter(work_id, volume_id, title, seq) do
    %Chapter{}
    |> Chapter.changeset(%{work_id: work_id, volume_id: volume_id, title: title, seq: seq})
    |> Repo.insert!()
  end

  defp insert_scene(work_id, chapter_id, title, seq) do
    %Scene{}
    |> Scene.changeset(%{work_id: work_id, chapter_id: chapter_id, title: title, seq: seq})
    |> Repo.insert!()
  end

  defp insert_draft(work_id, scene_id, content, status, revision) do
    %Draft{}
    |> Draft.changeset(%{
      work_id: work_id,
      scene_id: scene_id,
      content: content,
      status: status,
      revision: revision
    })
    |> Repo.insert!()
  end

  defp insert_summary(work_id, chapter_id, summary_text, status) do
    %ChapterSummary{}
    |> ChapterSummary.changeset(%{
      work_id: work_id,
      chapter_id: chapter_id,
      summary_text: summary_text,
      status: status
    })
    |> Repo.insert!()
  end
end

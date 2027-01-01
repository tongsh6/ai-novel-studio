defmodule NovelPersistence.ProseSearchRepoTest do
  use NovelPersistence.DataCase, async: false

  alias NovelFoundation.Enums.{AdoptionStatus, StructureStatus}
  alias NovelPersistence.{ProseSearchRepo, ReadingProjectionRepo, WorkRepo, WorkStructureRepo}
  alias NovelPersistence.Schemas.Draft

  @prose_01 "陈九斤蹲在矿区的出气口边上，把今天的灵气账单摊开在膝盖上。宗门的抽成又涨到了七成。"
  @prose_02 "夜里的矿区没有灯。他想起账单背面记下的那条旧巷——巷子尽头有一处废弃的出气口。"

  describe "search/3 查询整形" do
    test "≥3 字走 MATCH：命中带章出处与引用片段" do
      %{id: work_id, volume_id: volume_id} = seed_work()
      %{chapter: chapter} = seed_chapter(work_id, volume_id, "第01章：底层灵气账单", @prose_01)

      assert {:ok, %{hits: [hit]}} = ProseSearchRepo.search(work_id, "灵气账单")
      assert hit.chapter_id == chapter.id
      assert hit.chapter_title == "第01章：底层灵气账单"
      assert hit.chapter_seq == 1
      assert hit.snippet =~ "「灵气账单」"
    end

    test "2 字回退 LIKE：仍按作品命中并给出片段" do
      %{id: work_id, volume_id: volume_id} = seed_work()
      seed_chapter(work_id, volume_id, "第01章", @prose_01)
      seed_chapter(work_id, volume_id, "第02章", @prose_02)

      assert {:ok, %{hits: hits}} = ProseSearchRepo.search(work_id, "矿区")
      assert length(hits) == 2
      assert Enum.all?(hits, &(&1.snippet =~ "矿区"))
    end

    test "无命中与空查询诚实返回" do
      %{id: work_id, volume_id: volume_id} = seed_work()
      seed_chapter(work_id, volume_id, "第01章", @prose_01)

      assert {:ok, %{hits: []}} = ProseSearchRepo.search(work_id, "剑冢秘藏")
      assert {:error, :empty_query} = ProseSearchRepo.search(work_id, "  ")
      assert {:error, :invalid_search_limit} = ProseSearchRepo.search(work_id, "资料", limit: 0)
      assert {:error, :invalid_work_id} = ProseSearchRepo.search("not-a-uuid", "灵气账单")
    end

    test "tentative 草稿绝不进索引；跨作品隔离" do
      %{id: work_id, volume_id: volume_id} = seed_work()
      %{id: other_work, volume_id: other_volume} = seed_work()
      seed_chapter(work_id, volume_id, "第01章", @prose_01, "TENTATIVE")
      seed_chapter(other_work, other_volume, "串线章", @prose_01)

      assert {:ok, %{hits: []}} = ProseSearchRepo.search(work_id, "灵气账单")
    end
  end

  describe "搜索导航与结果集合" do
    test "同章多处命中按阅读 canonical 字节定位，包含后置匹配而不是首片段代替全文" do
      %{id: work_id, volume_id: volume_id} = seed_work()
      first = "竹叶🍃\r\n灯油尚有余量。"
      last = "灯油配方：两份菜籽油兑一份芝麻油，搅匀后静置。"
      %{chapter: chapter} = seed_chapter(work_id, volume_id, "谷中初醒", first)

      {scene, _slot} = attach(work_id, :scene, {:chapter, chapter.id}, "场2")

      insert_draft(work_id, scene.id, last, AdoptionStatus.edited_accepted(), 2)
      assert {:ok, reading} = ReadingProjectionRepo.chapter_content(chapter.id, work_id)
      assert [first_doc, last_doc] = Enum.map(reading.scenes, & &1.document)
      assert first_doc == NovelDomain.ProseDocument.from_text(first)
      assert last_doc == NovelDomain.ProseDocument.from_text(last)

      body = first <> "\n\n" <> last
      second = byte_size(first <> "\n\n")
      first_offset = byte_size("竹叶🍃\r\n")

      assert {:ok, %{hits: [hit], more_chapters: false}} =
               ProseSearchRepo.search(work_id, "灯油")

      assert hit.chapter_id == chapter.id
      assert hit.literal_match_count == 2
      assert hit.prose_total_chars == String.length(body)
      assert hit.source_hash == :crypto.hash(:sha256, body) |> Base.encode16(case: :lower)
      assert [early, later] = hit.literal_matches
      assert early.byte_range == %{start: first_offset, end: first_offset + byte_size("灯油")}
      assert later.byte_range == %{start: second, end: second + byte_size("灯油")}
      assert later.preview =~ "两份菜籽油兑一份芝麻油"

      for hit <- [early, later] do
        assert %{byte_range: %{start: from, end: stop}, text: text} = hit.excerpt
        assert String.valid?(text)
        assert text == binary_part(body, from, stop - from)
        assert from <= hit.byte_range.start and stop >= hit.byte_range.end
      end

      assert later.excerpt.text =~ "两份菜籽油兑一份芝麻油"

      assert [[^body]] =
               Repo.query!("SELECT content FROM prose_search_index WHERE chapter_id = ?", [
                 chapter.id
               ]).rows
    end

    test "UTF-8 预览切边保持原字节，省略号只用于展示" do
      %{id: work_id, volume_id: volume_id} = seed_work()
      body = String.duplicate("竹🍃", 20) <> "配方" <> String.duplicate("叶🍂", 70)
      seed_chapter(work_id, volume_id, "长章", body)

      assert {:ok, %{hits: [hit]}} = ProseSearchRepo.search(work_id, "配方")

      assert [%{excerpt: %{byte_range: %{start: from, end: stop}, text: text}} = match] =
               hit.literal_matches

      assert from > 0 and stop < byte_size(body)
      assert byte_size(text) <= 240
      assert String.valid?(text)
      assert binary_part(body, from, stop - from) == text
      assert match.preview == "…" <> text <> "…"
      refute String.contains?(text, "…")
    end

    test "章集合与章内匹配独立受限，不把返回数量伪装成完整结果" do
      %{id: work_id, volume_id: volume_id} = seed_work()

      for seq <- 1..3 do
        seed_chapter(work_id, volume_id, "章#{seq}", String.duplicate("资料。", 9))
      end

      assert {:ok, %{hits: hits, more_chapters: true}} =
               ProseSearchRepo.search(work_id, "资料", limit: 2)

      assert length(hits) == 2
      assert Enum.all?(hits, &(&1.literal_match_count == 9 and length(&1.literal_matches) == 4))

      assert {:ok, %{hits: [next_hit], more_chapters: false, next_offset: nil}} =
               ProseSearchRepo.search(work_id, "资料", limit: 2, offset: 2)

      refute next_hit.chapter_id in Enum.map(hits, & &1.chapter_id)
      scope = %{"from_chapter_seq" => 2, "to_chapter_seq" => 3}

      assert {:ok, %{hits: scoped, more_chapters: false, source_version: version}} =
               ProseSearchRepo.search(work_id, "资料", scope: scope)

      assert Enum.sort(Enum.map(scoped, & &1.chapter_seq)) == [2, 3]
      assert {:ok, ^version} = ProseSearchRepo.source_version(work_id, scope)

      assert {:ok, %{hits: [match], order_version: order, more_chapters: true}} =
               ProseSearchRepo.search(work_id, "资料。", scope: scope, limit: 1)

      assert {:ok, %{hits: [remaining], order_version: ^order, more_chapters: false}} =
               ProseSearchRepo.search(work_id, "资料。", scope: scope, limit: 1, offset: 1)

      assert Enum.sort([match.chapter_seq, remaining.chapter_seq]) == [2, 3]

      assert {:ok, %{hits: volume_hits}} =
               ProseSearchRepo.search(work_id, "资料",
                 scope: %{"volume_ref" => "volume:" <> volume_id}
               )

      assert length(volume_hits) == 3

      assert {:error, :invalid_search_scope} =
               ProseSearchRepo.search(work_id, "资料",
                 scope: Map.put(scope, "volume_ref", "volume:" <> volume_id)
               )

      assert {:error, :invalid_search_scope} =
               ProseSearchRepo.search(work_id, "资料",
                 scope: %{"from_chapter_seq" => 2, "to_chapter_seq" => 4}
               )

      assert {:ok, %{hits: [], more_chapters: false}} =
               ProseSearchRepo.search(work_id, "资料", limit: 2, offset: 3)

      assert Enum.all?(hits, fn hit ->
               Enum.map(hit.literal_matches, & &1.byte_range.start) == [0, 9, 18, 27]
             end)

      assert {:ok, %{hits: [], more_chapters: false}} =
               ProseSearchRepo.search(work_id, "未出现")
    end

    test "索引大小写折叠命中不伪造精确字面坐标" do
      %{id: work_id, volume_id: volume_id} = seed_work()
      seed_chapter(work_id, volume_id, "字母记录", "abc")

      assert {:ok, %{hits: [hit], more_chapters: false}} =
               ProseSearchRepo.search(work_id, "ABC")

      assert hit.literal_match_count == 0
      assert hit.literal_matches == []
      assert hit.snippet =~ "abc"
    end
  end

  describe "水位惰性重建" do
    test "新采纳的正文在下次检索时可见（无需采纳路径耦合）" do
      %{id: work_id, volume_id: volume_id} = seed_work()
      seed_chapter(work_id, volume_id, "第01章", @prose_01)

      assert {:ok, %{hits: [_]}} = ProseSearchRepo.search(work_id, "灵气账单")
      assert {:ok, %{hits: []}} = ProseSearchRepo.search(work_id, "旧巷尽头")

      seed_chapter(work_id, volume_id, "第02章", @prose_02)

      assert {:ok, %{hits: [hit]}} = ProseSearchRepo.search(work_id, "废弃的出气口")
      assert hit.chapter_title == "第02章"
    end

    test "资格检查只读；结构变化与当前正文版本变化使旧索引失去资格" do
      %{id: work_id, volume_id: volume_id} = seed_work()

      %{chapter: chapter, chapter_slot: chapter_slot, draft: draft, scene: scene} =
        seed_chapter(work_id, volume_id, "旧章名", @prose_01)

      seed_chapter(work_id, volume_id, "第二章", @prose_02)

      assert {:ok, %{hits: [old], source_version: old_version}} =
               ProseSearchRepo.search(work_id, "灵气账单")

      assert old.chapter_title == "旧章名"

      assert {:ok, %{hits: [^old], source_version: ^old_version}} =
               ProseSearchRepo.search(work_id, "灵气账单", qualification: true)

      assert {:ok, %{hits: [], source_version: ^old_version}} =
               ProseSearchRepo.search(work_id, "未出现的独立标记")

      assert {:ok, ^old_version} = ProseSearchRepo.source_version(work_id)

      watermark = fn ->
        Repo.query!(
          "SELECT indexed_at, source_fingerprint FROM prose_search_watermarks WHERE work_id = ?",
          [work_id]
        ).rows
      end

      original = watermark.()

      apply_structure(work_id, [{:rename_object, {:chapter, chapter.id}, "新章名"}])

      assert {:ok, current_version} = ProseSearchRepo.source_version(work_id)
      refute current_version == old_version
      assert watermark.() == original

      assert {:error, :stale_search_index} =
               ProseSearchRepo.search(work_id, "灵气账单", qualification: true)

      assert watermark.() == original

      assert [["旧章名"]] =
               Repo.query!("SELECT chapter_title FROM prose_search_index WHERE chapter_id = ?", [
                 chapter.id
               ]).rows

      assert {:ok, %{hits: [renamed]}} = ProseSearchRepo.search(work_id, "灵气账单")
      assert renamed.chapter_title == "新章名"
      assert renamed.chapter_seq == 1

      before_reorder = watermark.()
      empty_slot = {:slot, :chapter, Ecto.UUID.generate()}

      apply_structure(work_id, [
        {:reserve, empty_slot, {:volume, volume_id}, :last},
        {:move_slot, chapter_slot, {:volume, volume_id}, :last}
      ])

      assert {:ok, reorder_version} = ProseSearchRepo.source_version(work_id)
      assert [[_, indexed_version]] = before_reorder
      refute reorder_version == indexed_version
      assert watermark.() == before_reorder

      assert {:error, :stale_search_index} =
               ProseSearchRepo.search(work_id, "灵气账单", qualification: true)

      assert {:ok, %{hits: [reordered], source_version: ^reorder_version}} =
               ProseSearchRepo.search(work_id, "灵气账单")

      assert reordered.chapter_seq == 3
      assert reordered.snippet == renamed.snippet
      refute reordered.version == renamed.version

      refute renamed.version == old.version

      assert {:ok, %{hits: [^reordered]}} =
               ProseSearchRepo.search(work_id, "灵气账单", qualification: true)

      current = insert_draft(work_id, scene.id, @prose_01, AdoptionStatus.accepted(), 2)
      assert current.revision > draft.revision

      assert {:error, :stale_search_index} =
               ProseSearchRepo.search(work_id, "灵气账单", qualification: true)

      assert {:ok, %{hits: [versioned]}} = ProseSearchRepo.search(work_id, "灵气账单")
      assert versioned.snippet == renamed.snippet
      refute versioned.version == reordered.version

      insert_draft(
        work_id,
        scene.id,
        "同场改文：账单变成一张通行证。",
        AdoptionStatus.accepted(),
        3
      )

      original = watermark.()

      assert {:error, :stale_search_index} =
               ProseSearchRepo.search(work_id, "灵气账单", qualification: true)

      assert watermark.() == original
      assert {:ok, %{hits: []}} = ProseSearchRepo.search(work_id, "灵气账单")
      assert {:ok, %{hits: [fresh]}} = ProseSearchRepo.search(work_id, "通行证")
      assert fresh.chapter_id == chapter.id
    end

    test "同 scene 正式稿换版只索引当前正文，已替代版本不参与" do
      %{id: work_id, volume_id: volume_id} = seed_work()
      %{scene: scene} = seed_chapter(work_id, volume_id, "第01章", @prose_01)
      insert_draft(work_id, scene.id, "重写后的正文：他把账单折成了纸船。", AdoptionStatus.accepted(), 2)

      assert {:ok, %{hits: []}} = ProseSearchRepo.search(work_id, "灵气账单")
      assert {:ok, %{hits: [hit]}} = ProseSearchRepo.search(work_id, "折成了纸船")
      assert hit.snippet =~ "纸船"
    end
  end

  test "detached chapter keeps its content but only reachable chapters are searchable" do
    %{id: work_id, volume_id: volume_id} = seed_work()

    %{chapter: chapter, chapter_slot: slot} =
      seed_chapter(work_id, volume_id, "可脱挂章", @prose_01)

    assert {:ok, %{hits: [hit]}} = ProseSearchRepo.search(work_id, "灵气账单")
    assert hit.chapter_id == chapter.id

    apply_structure(work_id, [{:detach, slot}])

    assert {:error, :stale_search_index} =
             ProseSearchRepo.search(work_id, "灵气账单", qualification: true)

    assert {:ok, %{hits: []}} = ProseSearchRepo.search(work_id, "灵气账单")
    assert {:ok, detached} = ReadingProjectionRepo.chapter_content(chapter.id, work_id)
    assert detached.content == @prose_01
    refute detached.reachable

    apply_structure(work_id, [{:attach, slot, {:chapter, chapter.id}}])

    assert {:ok, %{hits: [reattached]}} = ProseSearchRepo.search(work_id, "灵气账单")
    assert reattached.chapter_id == chapter.id
    assert reattached.source_hash == hit.source_hash
  end

  describe "从人物页查回书稿" do
    test "无需人物档案，当前六章按目录取足全部字面命中，既不算候选也不写索引" do
      %{id: work, volume_id: volume} = seed_work()
      counts = [17, 13, 22, 21, 21, 10]
      titles = ~w(归 账 渡 土 还 谢)

      for {title, n} <- Enum.zip(titles, counts) do
        seed_chapter(work, volume, title, "夜里🕯，" <> String.duplicate("沈砚走进门。", n))
      end

      seed_chapter(work, volume, "未定稿", "沈砚未曾离开。", "TENTATIVE")
      other = seed_work()
      seed_chapter(other.id, other.volume_id, "另一部书", "沈砚。")
      assert {:ok, page} = ProseSearchRepo.mentions(work, " 沈砚 ")
      assert page.total_chapters == 6 and page.scanned == 6 and is_nil(page.next)
      assert Enum.map(page.hits, & &1.title) == titles
      assert Enum.map(page.hits, & &1.count) == counts
      assert Enum.all?(page.hits, &String.contains?(&1.preview, "沈砚走进门"))
      assert {:ok, %{hits: [], scanned: 6}} = ProseSearchRepo.mentions(work, "陈树生")
      assert {:error, :empty_query} = ProseSearchRepo.mentions(work, " ")

      assert {:ok, %{rows: []}} =
               Repo.query("SELECT work_id FROM prose_search_watermarks WHERE work_id = ?", [work])
    end

    test "续查按已查章节推进，原文变更后不能拼接旧结果" do
      %{id: work, volume_id: v} = seed_work()
      first = seed_chapter(work, v, "最初", "灯下。")
      for n <- 2..20, do: seed_chapter(work, v, to_string(n), "天亮了。")
      seed_chapter(work, v, "最后", "她说：柳娘子，柳娘子。")

      assert {:ok, %{hits: [], scanned: 20, total_chapters: 21, next: cursor}} =
               ProseSearchRepo.mentions(work, "柳娘子")

      refute is_nil(cursor)

      assert {:ok, %{hits: [hit], scanned: 21, next: nil}} =
               ProseSearchRepo.mentions(work, "柳娘子", cursor)

      assert hit.title == "最后" and hit.count == 2
      assert {:error, :stale_prose_search} = ProseSearchRepo.mentions(work, "天亮", cursor)
      insert_draft(work, first.scene.id, "柳娘子抬起头。", AdoptionStatus.edited_accepted(), 2)
      assert {:error, :stale_prose_search} = ProseSearchRepo.mentions(work, "柳娘子", cursor)
      assert {:ok, %{hits: [fresh]}} = ProseSearchRepo.mentions(work, "柳娘子")
      assert fresh.chapter_id == first.chapter.id and fresh.count == 1
      {:ok, body} = ReadingProjectionRepo.chapter_content(first.chapter.id, work)
      assert fresh.source_hash == body.source_hash
      apply_structure(work, [{:detach, first.chapter_slot}])

      assert {:ok, %{hits: [remaining], total_chapters: 20}} =
               ProseSearchRepo.mentions(work, "柳娘子")

      assert remaining.chapter_id == hit.chapter_id
    end
  end

  defp seed_work do
    {:ok, work} = WorkRepo.create(%{title: "检索测试作品"})
    {volume, _slot} = attach(work.id, :volume, {:work, work.id}, "卷")
    %{id: work.id, volume_id: volume.id}
  end

  test "新 Draft 必须直接是正式稿，旧候选态不能再创建" do
    attrs = %{
      work_id: Ecto.UUID.generate(),
      scene_id: Ecto.UUID.generate(),
      document: NovelDomain.ProseDocument.from_text("正式正文。"),
      revision: 1
    }

    refute Draft.changeset(%Draft{}, Map.put(attrs, :status, "TENTATIVE")).valid?

    for status <- [AdoptionStatus.accepted(), AdoptionStatus.edited_accepted()] do
      assert Draft.changeset(%Draft{}, Map.put(attrs, :status, status)).valid?
    end

    accepted =
      struct(
        Draft,
        Map.merge(attrs, %{id: Ecto.UUID.generate(), status: AdoptionStatus.accepted()})
      )

    assert Draft.changeset(accepted, %{status: AdoptionStatus.superseded()}).valid?
    refute Draft.changeset(accepted, %{status: AdoptionStatus.discarded()}).valid?
  end

  defp seed_chapter(work_id, volume_id, chapter_title, content, status \\ nil) do
    status = status || AdoptionStatus.accepted()

    {chapter, chapter_slot} = attach(work_id, :chapter, {:volume, volume_id}, chapter_title)
    {scene, _slot} = attach(work_id, :scene, {:chapter, chapter.id}, "场1")

    draft =
      if status == "TENTATIVE" do
        insert_legacy_draft(work_id, scene.id, content, status, 1)
      else
        insert_draft(work_id, scene.id, content, status, 1)
      end

    %{chapter: chapter, chapter_slot: chapter_slot, scene: scene, draft: draft}
  end

  defp attach(work_id, kind, owner, title) do
    slot = {:slot, kind, Ecto.UUID.generate()}

    object = %{
      id: Ecto.UUID.generate(),
      work_id: work_id,
      title: title,
      status: StructureStatus.planned()
    }

    apply_structure(work_id, [{:reserve, slot, owner, :last}, {:create_attach, slot, object}])
    {object, slot}
  end

  defp apply_structure(work_id, operations) do
    assert {:ok, {:ok, _}} =
             Repo.transaction(fn -> WorkStructureRepo.apply_slots(work_id, operations, []) end)
  end

  # 仅测试历史只读行：新 changeset 已不允许写 TENTATIVE。
  defp insert_legacy_draft(work_id, scene_id, content, status, revision) do
    %Draft{}
    |> Ecto.Changeset.change(%{
      work_id: work_id,
      scene_id: scene_id,
      document: NovelDomain.ProseDocument.from_text(content),
      status: status,
      revision: revision
    })
    |> Repo.insert!()
  end

  defp insert_draft(work_id, scene_id, content, status, revision) do
    # 测试使用与正式版本替换相同的状态边界，不能靠制造多个现役稿测试查询回读。
    import Ecto.Query

    current =
      Repo.one(
        from(d in Draft,
          where:
            d.work_id == ^work_id and d.scene_id == ^scene_id and
              d.status in ["ACCEPTED", "EDITED_ACCEPTED"]
        )
      )

    revision =
      if current do
        replaced = current |> Draft.supersede_changeset() |> Repo.update!()
        max(revision, replaced.revision + 1)
      else
        revision
      end

    %Draft{}
    |> Draft.changeset(%{
      work_id: work_id,
      scene_id: scene_id,
      document: NovelDomain.ProseDocument.from_text(content),
      status: status,
      revision: revision
    })
    |> Repo.insert!()
  end
end

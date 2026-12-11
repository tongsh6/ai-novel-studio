defmodule NovelPersistence.ReadingSlotProjectionTest do
  use ExUnit.Case, async: true

  alias NovelDomain.{ExportDocument, ProseDocument, StructureProposal, WorkStructure}
  alias NovelFoundation.ID
  alias NovelPersistence.{ProseSearchRepo, ReadingProjectionRepo}

  defp fixture do
    w = ID.uuid()
    blank = %{work_id: w, slots: [], volumes: [], chapters: [], scenes: []}

    object = fn title, extra ->
      Map.merge(%{id: ID.uuid(), work_id: w, title: title, status: "PLANNED"}, extra)
    end

    slot = fn kind -> {:slot, kind, ID.uuid()} end
    v = object.("渡口", %{blueprint: %{"goal_conflict" => "查清旧账"}})
    a = object.("初遇", %{summary: "发现线索", plan_direction: %{}})
    b = object.("后文", %{summary: "追问证人", plan_direction: %{}})
    s1 = object.("雨夜", %{})
    s2 = object.("旧账", %{})
    s3 = object.("证词", %{})
    vol = slot.(:volume)
    empty_volume = slot.(:volume)
    ch1 = slot.(:chapter)
    empty_chapter = slot.(:chapter)
    ch3 = slot.(:chapter)
    first = slot.(:scene)
    empty_scene = slot.(:scene)
    second = slot.(:scene)
    third = slot.(:scene)

    ops = [
      {:reserve, vol, {:work, w}, :first},
      {:create_attach, vol, v},
      {:reserve, empty_volume, {:work, w}, :first},
      {:reserve, ch1, {:volume, v.id}, :last},
      {:create_attach, ch1, a},
      {:reserve, empty_chapter, {:volume, v.id}, :last},
      {:reserve, ch3, {:volume, v.id}, :last},
      {:create_attach, ch3, b},
      {:reserve, first, {:chapter, a.id}, :last},
      {:create_attach, first, s1},
      {:reserve, empty_scene, {:chapter, a.id}, :last},
      {:reserve, second, {:chapter, a.id}, :last},
      {:create_attach, second, s2},
      {:reserve, third, {:chapter, b.id}, :last},
      {:create_attach, third, s3}
    ]

    assert {:ok, %{next: state}} = WorkStructure.apply_slots(blank, ops)

    drafts =
      Map.new([{s1, "雨落渡口。"}, {s2, "打开旧账。"}, {s3, "证人开口。"}], fn {scene, text} ->
        {scene.id,
         %{
           id: ID.uuid(),
           scene_id: scene.id,
           revision: 1,
           document: ProseDocument.from_text(text)
         }}
      end)

    %{
      state: state,
      drafts: drafts,
      a: a,
      b: b,
      v: v,
      s1: s1,
      s2: s2,
      s3: s3,
      vol: vol,
      first: first,
      second: second,
      third: third,
      ch1: ch1,
      ch3: ch3,
      empty_chapter: empty_chapter,
      empty_volume: empty_volume,
      empty_scene: empty_scene
    }
  end

  test "one authoritative reading projection distinguishes empty slots, unknown global positions and actual bodies" do
    x = fixture()

    assert {:ok, %{toc: toc, chapters: [a, b]}} =
             ReadingProjectionRepo.project(x.state, x.drafts, %{}, "雨渡")

    [gap, volume] = toc.volumes
    assert gap.id == nil and gap.children_known == false and gap.chapters == []
    assert gap.slot_ref == StructureProposal.wire(x.empty_volume)
    assert toc.known_chapter_positions == 3 and toc.unknown_volume_positions == 1

    assert Enum.map(volume.chapters, &{&1.id, &1.seq, &1.chapter_seq_complete}) ==
             [{x.a.id, 1, false}, {nil, 2, false}, {x.b.id, 3, false}]

    assert Enum.at(volume.chapters, 1).slot_ref == StructureProposal.wire(x.empty_chapter)
    assert Enum.map(volume.chapters, & &1.has_prose) == [true, nil, true]
    assert a.content == "雨落渡口。\n\n打开旧账。"
    assert b.content == "证人开口。"
    assert Enum.map(a.scenes, &{&1.id, &1.seq}) == [{x.s1.id, 1}, {x.s2.id, 3}]
    assert Enum.at(a.scene_positions, 1).slot_ref == StructureProposal.wire(x.empty_scene)
    assert Enum.at(a.scene_positions, 1).object_id == nil
    assert length(a.scene_positions) == 3
    assert toc.total_word_count == a.word_count + b.word_count

    rows = ProseSearchRepo.projection_rows([a, b])

    assert Map.new(rows, fn {id, _, position, text, _} ->
             {id, {position.chapter_seq_complete, text}}
           end) ==
             %{x.a.id => {false, a.content}, x.b.id => {false, b.content}}

    assert a.chapter_summary == nil and b.chapter_summary == nil

    md =
      ExportDocument.render("雨渡", toc.volumes, Map.new([a, b], &{&1.id, &1.scenes}), %{
        exported_at: "test",
        total_word_count: toc.total_word_count
      })

    assert md =~ "卷内第3章（全书章号未确定） 后文"
    assert md =~ "雨落渡口。" and md =~ "打开旧账。" and md =~ "证人开口。"
    refute md =~ "空章位置"
    refute md =~ "空卷位置"
    assert md =~ "章节总数：2"
  end

  test "SQLite document encoding preserves source identity, chapter bytes and search version" do
    x = fixture()
    text = "字面 # 标题 e\u0301\r\n\r  "
    first = x.drafts[x.s1.id]
    doc = ProseDocument.from_text(text)
    type = NovelPersistence.ProseDocumentType
    adapter = Ecto.Adapters.SQLite3

    assert {:ok, json} = Ecto.Type.adapter_dump(adapter, type, doc)
    assert Jason.decode!(json)["schema_version"] == "prose-document/v1"
    assert {:ok, ^doc} = Ecto.Type.adapter_load(adapter, type, json)
    assert :error = Ecto.Type.adapter_load(adapter, type, Jason.encode!(text))
    drafts = put_in(x.drafts, [x.s1.id, :document], doc)

    body = text <> "\n\n打开旧账。"
    source_hash = :crypto.hash(:sha256, body) |> Base.encode16(case: :lower)
    second = x.drafts[x.s2.id]

    base_hash =
      :crypto.hash(
        :sha256,
        :erlang.term_to_binary(
          {x.a.id,
           [
             {x.s1.id, first.id, first.revision, text},
             {x.s2.id, second.id, second.revision, "打开旧账。"}
           ]}
        )
      )
      |> Base.encode16(case: :lower)

    summaries = %{x.a.id => [%{revision_base: source_hash, summary_text: "既有摘要"}]}

    assert {:ok, %{chapters: [a, b]}} =
             ReadingProjectionRepo.project(x.state, drafts, summaries, "雨渡")

    assert a.content == body
    assert a.source_hash == source_hash
    assert a.base_hash == base_hash
    assert a.chapter_summary == "既有摘要"
    assert hd(a.scenes).document == doc

    # A pure storage cutover must not revoke existing source fingerprints.
    text_scenes = Enum.map(a.scenes, &Map.delete(&1, :document))

    version =
      :crypto.hash(
        :sha256,
        :erlang.term_to_binary(
          {a.id, a.title, a.seq, a.chapter_seq_complete, a.volume_ref, a.slot_ref, base_hash,
           text_scenes},
          [:deterministic]
        )
      )
      |> Base.encode16(case: :lower)

    assert {_, _, _, ^body, ^version} =
             Enum.find(ProseSearchRepo.projection_rows([a, b]), &(elem(&1, 0) == a.id))
  end

  test "an actual empty chapter correction preserves assets and does not accept a stale or written target" do
    x = fixture()

    chapter = %{
      id: ID.uuid(),
      work_id: x.state.work_id,
      title: "误建空章",
      status: "PLANNED",
      summary: "原章纲",
      plan_direction: %{}
    }

    scene = %{id: ID.uuid(), work_id: x.state.work_id, title: "保留的场", status: "PLANNED"}
    scene_slot = {:slot, :scene, ID.uuid()}

    assert {:ok, %{next: state}} =
             WorkStructure.apply_slots(x.state, [
               {:create_attach, x.empty_chapter, chapter},
               {:reserve, scene_slot, {:chapter, chapter.id}, :first},
               {:create_attach, scene_slot, scene}
             ])

    assert {:ok, %{toc: toc, chapters: [a, empty, b]}} =
             ReadingProjectionRepo.project(state, x.drafts, %{}, "雨渡")

    [_, %{chapters: [first, middle, last]}] = toc.volumes
    assert first.available_actions == [] and last.available_actions == []
    assert [action] = middle.available_actions
    assert action["target_ref"] == "chapter:" <> chapter.id
    assert action["payload"]["slot_ref"] == StructureProposal.wire(x.empty_chapter)
    assert empty.has_prose == false

    alias NovelDomain.AuthorActionInput
    assert {:ok, plan} = AuthorActionInput.empty_chapter_plan(empty, action)

    stale =
      put_in(action, ["payload", "binding_revision"], action["payload"]["binding_revision"] + 1)

    assert {:error, :slot_binding_stale} = AuthorActionInput.empty_chapter_plan(empty, stale)

    drafts =
      Map.put(x.drafts, scene.id, %{
        id: ID.uuid(),
        scene_id: scene.id,
        revision: 1,
        document: ProseDocument.from_text("。")
      })

    assert {:ok, %{chapters: [_, written, _]}} =
             ReadingProjectionRepo.project(state, drafts, %{}, "雨渡")

    assert written.has_prose
    assert AuthorActionInput.empty_chapter_action(written) == nil

    assert {:error, :chapter_correction_unavailable} =
             AuthorActionInput.empty_chapter_plan(written, action)

    assert {:ok, %{next: corrected}} =
             WorkStructure.apply_slots(state, plan.operations, plan.expected_bindings)

    assert corrected.chapters == state.chapters
    assert corrected.scenes == state.scenes
    assert Enum.any?(corrected.slots, &(&1.id == elem(scene_slot, 2)))

    assert {:ok, %{toc: after_toc, chapters: [new_a, new_b]}} =
             ReadingProjectionRepo.project(corrected, x.drafts, %{}, "雨渡")

    assert Enum.map(new_a.scenes, & &1.draft_id) == Enum.map(a.scenes, & &1.draft_id)
    assert {new_a.base_hash, new_b.base_hash} == {a.base_hash, b.base_hash}
    assert [_, %{chapters: [^first, moved]}] = after_toc.volumes
    assert moved.id == b.id and moved.seq == 2
    assert after_toc.known_chapter_positions == 2
  end

  test "actual prose presence and source bytes agree across the directory, reading, editing, search and export" do
    x = fixture()
    # The same Unicode input is material for every consumer; effective word count
    # is a different fact. Historical accepted whitespace-only drafts are real.
    blank = "\u0085\u3000"
    literal = "\uFEFF。"

    drafts =
      x.drafts
      |> put_in([x.s1.id, :document], ProseDocument.from_text(blank))
      |> put_in([x.s2.id, :document], ProseDocument.from_text(literal))
      |> put_in([x.s3.id, :document], ProseDocument.from_text(blank))

    assert {:ok, %{toc: toc, chapters: [a, b]} = actual} =
             ReadingProjectionRepo.project(x.state, drafts, %{}, "雨渡")

    [_, volume] = toc.volumes
    assert Enum.map(volume.chapters, & &1.has_prose) == [true, nil, false]
    assert Enum.map(a.scenes, & &1.has_prose) == [false, true]
    assert a.content == literal and a.word_count == 0
    assert b.content == "" and b.word_count == 0

    assert NovelPersistence.WorkArchiveRepo.reading_stats(actual, ~D[2026-12-09]).chapters_with_prose ==
             1

    assert [{_, _, _, ^literal, _}] = ProseSearchRepo.projection_rows([a, b])
    assert {:ok, page} = NovelDomain.ProseRevision.page(a, 0)
    assert Enum.map_join(page.segments, & &1.text) == literal
    assert [ref] = NovelDomain.ProseRevision.references(a)
    assert is_binary(ref)

    md =
      ExportDocument.render("雨渡", toc.volumes, %{a.id => a.scenes, b.id => b.scenes}, %{
        exported_at: "test",
        total_word_count: 0
      })

    assert md =~ literal
    assert md =~ "本章暂无已采纳正文"
    refute md =~ blank
  end

  test "current statistics and metadata exclude detached assets and distinguish empty positions from unwritten scenes" do
    x = fixture()
    today = ~D[2026-12-09]

    drafts =
      Map.new(x.drafts, fn {id, draft} ->
        {id, Map.put(draft, :inserted_at, ~U[2026-12-09 00:00:00Z])}
      end)

    {:ok, reading} = ReadingProjectionRepo.project(x.state, drafts, %{}, "雨渡")
    stats = NovelPersistence.WorkArchiveRepo.reading_stats(reading, today)
    assert stats.volumes == 1 and stats.volume_positions == 2
    assert stats.chapters == 2 and stats.chapter_positions == 3
    assert stats.empty_chapter_positions == 1 and stats.unknown_volume_positions == 1
    assert stats.chapters_with_prose == 2 and stats.drafts_accepted == 3
    assert stats.words_total == 12 and stats.words_today == 12
    {:ok, directory} = WorkStructure.slot_directory(x.state)

    metadata =
      Map.new(drafts, fn {id, draft} ->
        {id, %{id: draft.id, revision: draft.revision, present: id != x.s2.id}}
      end)

    positions = ReadingProjectionRepo.project_positions(directory, metadata)
    [empty_volume, actual_volume] = positions.volumes
    refute empty_volume.children_known
    [a, gap, b] = actual_volume.chapters
    assert a.has_prose and b.has_prose
    assert a.scene_coverage == %{known: 3, attached: 2, with_prose: 1}
    assert gap.id == nil and gap.scene_coverage == nil
    assert Enum.map(a.scene_positions, & &1.has_prose) == [true, false, false]
    assert Enum.all?(a.scene_positions, &(not Map.has_key?(&1, :content)))
    assert {:ok, %{next: detached}} = WorkStructure.apply_slots(x.state, [{:detach, x.vol}])
    {:ok, hidden} = ReadingProjectionRepo.project(detached, drafts, %{}, "雨渡")
    hidden_stats = NovelPersistence.WorkArchiveRepo.reading_stats(hidden, today)
    assert hidden_stats.words_total == 0 and hidden_stats.drafts_accepted == 0
    assert hidden_stats.chapters == 0 and hidden_stats.chapter_positions == 0
    assert hidden_stats.unknown_volume_positions == 2
  end

  test "structure maintenance is driven by actual changed chapter-body versions, not position or artifact type" do
    x = fixture()
    {:ok, %{chapters: [a, b]}} = ReadingProjectionRepo.project(x.state, x.drafts, %{}, "雨渡")

    prior = %{
      a.id => [%{revision_base: a.source_hash, summary_text: "A"}],
      b.id => [%{revision_base: b.source_hash, summary_text: "B"}]
    }

    assert {:ok, move} =
             WorkStructure.apply_slots(x.state, [
               {:move_slot, x.second, {:chapter, x.b.id}, {:before, x.third}}
             ])

    moved = Map.put(move, :before, x.state)

    {:ok, %{chapters: [new_a, new_b]}} =
      ReadingProjectionRepo.project(move.next, x.drafts, prior, "雨渡")

    assert MapSet.new(ReadingProjectionRepo.structure_summary_targets(moved, x.drafts, prior)) ==
             MapSet.new([
               %{chapter_id: a.id, source_hash: new_a.source_hash},
               %{chapter_id: b.id, source_hash: new_b.source_hash}
             ])

    assert ReadingProjectionRepo.structure_summary_targets(moved, x.drafts, %{
             a.id => [%{revision_base: new_a.source_hash, summary_text: "当前有效A"}]
           }) ==
             [%{chapter_id: b.id, source_hash: new_b.source_hash}]

    assert {:ok, empty_move} =
             WorkStructure.apply_slots(x.state, [
               {:move_slot, x.empty_scene, {:chapter, x.b.id}, :last}
             ])

    assert ReadingProjectionRepo.structure_summary_targets(
             Map.put(empty_move, :before, x.state),
             x.drafts,
             prior
           ) == []

    assert {:ok, detach_volume} = WorkStructure.apply_slots(x.state, [{:detach, x.vol}])

    assert ReadingProjectionRepo.structure_summary_targets(
             Map.put(detach_volume, :before, x.state),
             x.drafts,
             prior
           ) == []

    assert {:ok, emptied} =
             WorkStructure.apply_slots(x.state, [
               {:move_slot, x.first, {:chapter, x.b.id}, :last},
               {:move_slot, x.second, {:chapter, x.b.id}, :last}
             ])

    assert [%{chapter_id: id}] =
             ReadingProjectionRepo.structure_summary_targets(
               Map.put(emptied, :before, x.state),
               x.drafts,
               prior
             )

    assert id == b.id
    assert ReadingProjectionRepo.summary_targets(a, a) == []

    assert ReadingProjectionRepo.summary_targets(a, new_a) == [
             %{chapter_id: a.id, source_hash: new_a.source_hash}
           ]
  end

  test "moving a scene changes chapter material and summary eligibility without altering the original draft" do
    x = fixture()
    {:ok, %{chapters: [a, b]}} = ReadingProjectionRepo.project(x.state, x.drafts, %{}, "雨渡")

    summaries = %{
      a.id => [%{revision_base: a.source_hash, summary_text: "原摘要A"}],
      b.id => [%{revision_base: b.source_hash, summary_text: "原摘要B"}]
    }

    {:ok, %{chapters: before}} = ReadingProjectionRepo.project(x.state, x.drafts, summaries, "雨渡")
    assert Enum.map(before, & &1.chapter_summary) == ["原摘要A", "原摘要B"]

    assert {:ok, %{next: moved}} =
             WorkStructure.apply_slots(
               x.state,
               [{:move_slot, x.second, {:chapter, x.b.id}, {:before, x.third}}]
             )

    {:ok, %{chapters: [new_a, new_b]}} =
      ReadingProjectionRepo.project(moved, x.drafts, summaries, "雨渡")

    assert new_a.content == "雨落渡口。"
    assert new_b.content == "打开旧账。\n\n证人开口。"
    assert new_a.chapter_summary == nil and new_b.chapter_summary == nil
    assert new_a.source_hash != a.source_hash and new_b.source_hash != b.source_hash
    assert hd(new_b.scenes).id == x.s2.id
    assert hd(new_b.scenes).draft_id == x.drafts[x.s2.id].id

    assert ProseSearchRepo.projection_rows(before) !=
             ProseSearchRepo.projection_rows([new_a, new_b])

    assert {:ok, %{next: detached}} = WorkStructure.apply_slots(moved, [{:detach, x.vol}])

    assert {:ok, %{chapters: [], toc: %{total_word_count: 0}}} =
             ReadingProjectionRepo.project(detached, x.drafts, summaries, "雨渡")

    assert detached.chapters == x.state.chapters
    assert detached.scenes == x.state.scenes
  end
end

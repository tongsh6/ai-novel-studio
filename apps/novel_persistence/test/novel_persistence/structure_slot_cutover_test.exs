Code.require_file(
  Path.expand("../../priv/repo/migrations/20261210000001_b93_structure_slot_cutover.exs", __DIR__)
)

defmodule NovelPersistence.StructureSlotCutoverTest do
  use ExUnit.Case, async: true
  alias NovelDomain.WorkStructure, as: Structure
  alias NovelPersistence.Repo.Migrations.B93StructureSlotCutover, as: Cutover
  alias NovelFoundation.ID

  defp legacy do
    w = ID.uuid()
    w2 = ID.uuid()
    a = %{id: ID.uuid(), work_id: w, title: "A", status: "PLANNED", seq: 1}
    b = %{id: ID.uuid(), work_id: w, title: "B", status: "PLANNED", seq: 2}
    c1 = %{id: ID.uuid(), work_id: w, title: "C1", status: "DRAFTING", seq: 1, volume_id: a.id}
    c2 = %{id: ID.uuid(), work_id: w, title: "C2", status: "PLANNED", seq: 2, volume_id: a.id}
    c3 = %{id: ID.uuid(), work_id: w, title: "C3", status: "COMPLETED", seq: 3, volume_id: b.id}

    scene = %{
      id: ID.uuid(),
      work_id: w,
      title: "S",
      status: "DRAFTING",
      seq: 1,
      chapter_id: c1.id
    }

    %{works: [w, w2], volumes: [b, a], chapters: [c3, c1, c2], scenes: [scene]}
  end

  test "one-to-one migration retains real content identities and local/global order, with no fake chapter or scene" do
    old = legacy()
    [w, empty_work] = old.works
    assert {:ok, [state, empty]} = Cutover.plan(old)
    assert state.work_id == w
    assert empty == %{work_id: empty_work, slots: [], volumes: [], chapters: [], scenes: []}
    assert length(state.slots) == 6
    assert :ok = Structure.validate(state)
    assert Enum.sort(state.volumes) == Enum.sort(Enum.map(old.volumes, &Map.drop(&1, [:seq])))

    assert Enum.sort(state.chapters) ==
             Enum.sort(Enum.map(old.chapters, &Map.drop(&1, [:seq, :volume_id])))

    assert state.scenes == Enum.map(old.scenes, &Map.drop(&1, [:seq, :chapter_id]))
    [c3, c1, c2] = old.chapters
    [b, a] = old.volumes

    assert {:ok, %{volumes: [first, second], known_chapter_positions: 3}} =
             Structure.slot_directory(state)

    assert first.object_ref == {:volume, a.id}
    assert second.object_ref == {:volume, b.id}

    assert Enum.map(first.children, &{&1.seq, &1.chapter_seq, &1.object_ref}) ==
             [{1, 1, {:chapter, c1.id}}, {2, 2, {:chapter, c2.id}}]

    assert [%{seq: 1, chapter_seq: 3, object_ref: {:chapter, id}, children: []}] = second.children
    assert id == c3.id
    assert [%{object_ref: {:scene, scene_id}}] = hd(first.children).children
    assert scene_id == hd(old.scenes).id
  end

  test "migration does not reinterpret invalid legacy numbering or invent missing parents" do
    old = legacy()
    [c3, c1, c2] = old.chapters
    [b, a] = old.volumes

    for chapters <- [
          [%{c3 | seq: 4}, c1, c2],
          [%{c3 | volume_id: ID.uuid()}, c1, c2],
          [%{c3 | volume_id: a.id}, %{c1 | volume_id: b.id}, c2],
          [%{c3 | status: "ARCHIVED"}, c1, c2],
          [%{c3 | work_id: List.last(old.works)}, c1, c2]
        ] do
      assert {:error, _} = Cutover.plan(%{old | chapters: chapters})
    end

    assert {:error, _} = Cutover.plan(%{old | volumes: [b, %{a | seq: 3}]})
    assert {:error, _} = Cutover.plan(%{old | scenes: [%{hd(old.scenes) | seq: 3}]})

    assert {:error, :invalid_legacy_work_scope} =
             Cutover.plan(%{old | works: [List.last(old.works)]})
  end
end

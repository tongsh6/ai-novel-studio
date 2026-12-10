defmodule NovelPersistence.StructureSlotStoreTest do
  use ExUnit.Case, async: true

  alias NovelDomain.WorkStructure, as: Structure
  alias NovelFoundation.ID
  alias NovelPersistence.WorkStructureRepo.SlotStore
  alias NovelPersistence.Schemas.{Volume, Chapter, Scene, VolumeSlot, ChapterSlot, SceneSlot}

  defp row(work_id, title, fields \\ %{}),
    do: Map.merge(%{id: ID.uuid(), work_id: work_id, title: title, status: "PLANNED"}, fields)

  defp reserve(kind, owner), do: {:reserve, {:slot, kind, ID.uuid()}, owner, :last}

  defp fixture do
    w = ID.uuid()
    empty = %{work_id: w, slots: [], volumes: [], chapters: [], scenes: []}
    v1 = row(w, "卷甲")
    v2 = row(w, "卷乙")
    c1 = row(w, "章甲", %{summary: "原章纲"})
    c2 = row(w, "章乙")
    scene = row(w, "场甲")
    va = reserve(:volume, {:work, w})
    vb = reserve(:volume, {:work, w})
    ca = reserve(:chapter, {:volume, v1.id})
    cb = reserve(:chapter, {:volume, v2.id})
    sc = reserve(:scene, {:chapter, c1.id})
    a = elem(va, 1)
    b = elem(vb, 1)
    c = elem(ca, 1)
    d = elem(cb, 1)
    e = elem(sc, 1)

    operations = [
      va,
      {:create_attach, a, v1},
      vb,
      {:create_attach, b, v2},
      ca,
      {:create_attach, c, c1},
      cb,
      {:create_attach, d, c2},
      sc,
      {:create_attach, e, scene}
    ]

    assert {:ok, plan} = Structure.apply_slots(empty, operations)

    %{
      empty: empty,
      state: plan.next,
      creation: plan,
      w: w,
      a: a,
      b: b,
      c: c,
      d: d,
      e: e,
      v1: v1,
      v2: v2,
      c1: c1,
      c2: c2,
      scene: scene
    }
  end

  test "new content is inserted before its typed slot; object writes contain no legacy position fields" do
    x = fixture()
    assert {:ok, steps} = SlotStore.write_plan(x.empty, x.creation)
    {objects, slots} = Enum.split(steps, 5)

    assert Enum.sort(Enum.map(objects, fn {:insert, schema, _} -> schema end)) ==
             Enum.sort([Volume, Volume, Chapter, Chapter, Scene])

    assert Enum.sort(Enum.map(slots, fn {:insert, schema, _} -> schema end)) ==
             Enum.sort([VolumeSlot, VolumeSlot, ChapterSlot, ChapterSlot, SceneSlot])

    for {:insert, _schema, attrs} <- objects do
      refute Map.has_key?(attrs, :seq)
      refute Map.has_key?(attrs, :chapter_id)
      refute Map.has_key?(attrs, :volume_id)
      assert attrs.work_id == x.w
    end

    assert Enum.any?(objects, fn
             {:insert, Chapter, %{id: id, summary: "原章纲"}} -> id == x.c1.id
             _ -> false
           end)

    for slot <- x.state.slots do
      encoded = SlotStore.encode_slot(slot)
      assert SlotStore.decode_slot(slot.kind, encoded) == slot
    end
  end

  test "swapping occupied volumes releases both unique bindings before final writes and touches no content" do
    x = fixture()
    a_id = elem(x.a, 2)
    b_id = elem(x.b, 2)
    assert {:ok, plan} = Structure.apply_slots(x.state, [{:swap_attachments, x.a, x.b}])
    assert {:ok, steps} = SlotStore.write_plan(x.state, plan)
    [release1, release2, final1, final2] = steps
    releases = [release1, release2]

    assert Enum.sort(releases) ==
             Enum.sort([
               {:release, VolumeSlot, a_id, %{volume_id: nil}},
               {:release, VolumeSlot, b_id, %{volume_id: nil}}
             ])

    final = Map.new([final1, final2], fn {:update, VolumeSlot, id, attrs} -> {id, attrs} end)
    assert final[a_id] == %{seq: 1, volume_id: x.v2.id, binding_revision: 2}
    assert final[b_id] == %{seq: 2, volume_id: x.v1.id, binding_revision: 2}
    assert plan.next.chapters == x.state.chapters
    assert plan.next.scenes == x.state.scenes
  end

  test "moving a chapter slot across owners temporarily releases both colliding positions, without rewriting its object" do
    x = fixture()
    c_id = elem(x.c, 2)
    d_id = elem(x.d, 2)

    assert {:ok, plan} =
             Structure.apply_slots(x.state, [
               {:move_slot, x.c, {:volume, x.v2.id}, {:before, x.d}}
             ])

    assert {:ok, steps} = SlotStore.write_plan(x.state, plan)
    {temporary, final} = Enum.split(steps, 2)
    temporary_rows = Map.new(temporary, fn {:release, ChapterSlot, id, attrs} -> {id, attrs} end)
    assert Map.keys(temporary_rows) |> Enum.sort() == Enum.sort([c_id, d_id])
    assert temporary_rows[c_id].seq > 2 and temporary_rows[d_id].seq > 2
    assert temporary_rows[c_id].seq != temporary_rows[d_id].seq
    refute Map.has_key?(temporary_rows[c_id], :binding_revision)
    refute Map.has_key?(temporary_rows[c_id], :chapter_id)
    final_rows = Map.new(final, fn {:update, ChapterSlot, id, attrs} -> {id, attrs} end)

    assert final_rows[c_id] == %{
             volume_id: x.v2.id,
             chapter_id: x.c1.id,
             seq: 1,
             binding_revision: 2
           }

    assert final_rows[d_id] == %{
             volume_id: x.v2.id,
             chapter_id: x.c2.id,
             seq: 2,
             binding_revision: 1
           }

    assert plan.next.chapters == x.state.chapters
    assert plan.next.scenes == x.state.scenes
  end

  test "detach/remove followed by a new slot deletes only the relationship and preserves original assets" do
    x = fixture()
    c_id = elem(x.c, 2)
    fresh = reserve(:chapter, {:volume, x.v1.id})
    target = elem(fresh, 1)
    new_id = elem(target, 2)

    assert {:ok, plan} =
             Structure.apply_slots(x.state, [
               {:detach, x.c},
               {:remove_slot, x.c},
               fresh,
               {:attach, target, {:chapter, x.c1.id}}
             ])

    assert {:ok, steps} = SlotStore.write_plan(x.state, plan)

    assert steps == [
             {:delete, ChapterSlot, c_id},
             {:insert, ChapterSlot,
              %{
                id: new_id,
                work_id: x.w,
                volume_id: x.v1.id,
                seq: 1,
                chapter_id: x.c1.id,
                binding_revision: 1
              }}
           ]

    assert plan.next.chapters == x.state.chapters
    assert plan.next.scenes == x.state.scenes
  end

  test "no-op structural plans do not create temporary writes or silently accept unknown object fields" do
    x = fixture()

    assert {:ok, plan} =
             Structure.apply_slots(x.state, [
               {:swap_attachments, x.a, x.b},
               {:swap_attachments, x.a, x.b}
             ])

    assert {:ok, []} = SlotStore.write_plan(x.state, plan)

    hole = reserve(:scene, {:chapter, x.c1.id})
    invalid = row(x.w, "非法额外字段", %{arbitrary: "not a scene field"})

    assert {:ok, plan} =
             Structure.apply_slots(x.state, [hole, {:create_attach, elem(hole, 1), invalid}])

    assert {:error, :invalid_structure_object_fields} = SlotStore.write_plan(x.state, plan)
  end
end

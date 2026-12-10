defmodule NovelDomain.WorkStructureTest do
  use ExUnit.Case, async: true

  alias NovelDomain.WorkStructure, as: Structure
  alias NovelFoundation.ID

  defp blank do
    %{work_id: ID.uuid(), volumes: [], chapters: [], scenes: [], slots: []}
  end

  defp row(s, title, extras \\ %{}) do
    Map.merge(%{id: ID.uuid(), work_id: s.work_id, title: title, status: "PLANNED"}, extras)
  end

  defp ref(kind), do: {:slot, kind, ID.uuid()}

  defp apply!(s, operations, expected \\ []) do
    assert {:ok, %{next: next}} = Structure.apply_slots(s, operations, expected)
    assert :ok = Structure.validate(next)
    next
  end

  defp slot!(s, ref) do
    assert {:ok, binding} = Structure.slot_binding(s, ref)
    binding
  end

  defp directory!(s) do
    assert {:ok, directory} = Structure.slot_directory(s)
    directory
  end

  defp fixture do
    s = blank()
    va = row(s, "卷A", %{blueprint: %{"goal_conflict" => "A的设计"}})
    vb = row(s, "卷B", %{blueprint: %{"goal_conflict" => "B的设计"}})
    ca = row(s, "章A", %{summary: "A的章纲", plan_direction: %{"source_ref" => "artifact:a"}})
    cb = row(s, "章B", %{summary: "B的章纲"})
    sa = row(s, "场A")
    sb = row(s, "场B")
    a = ref(:volume)
    b = ref(:volume)
    c = ref(:chapter)
    d = ref(:chapter)
    e = ref(:scene)
    f = ref(:scene)

    ops = [
      {:reserve, a, {:work, s.work_id}, :last},
      {:create_attach, a, va},
      {:reserve, b, {:work, s.work_id}, :last},
      {:create_attach, b, vb},
      {:reserve, c, {:volume, va.id}, :last},
      {:create_attach, c, ca},
      {:reserve, d, {:volume, vb.id}, :last},
      {:create_attach, d, cb},
      {:reserve, e, {:chapter, ca.id}, :last},
      {:create_attach, e, sa},
      {:reserve, f, {:chapter, cb.id}, :last},
      {:create_attach, f, sb}
    ]

    %{
      state: apply!(s, ops),
      a: a,
      b: b,
      c: c,
      d: d,
      e: e,
      f: f,
      va: va,
      vb: vb,
      ca: ca,
      cb: cb,
      sa: sa,
      sb: sb
    }
  end

  test "three levels use the same explicit operations and preserve content identities when volumes swap" do
    x = fixture()
    s = x.state

    assert {:ok, %{next: swapped, slot_changes: changes, created_objects: []}} =
             Structure.apply_slots(s, [{:swap_attachments, x.a, x.b}])

    assert :ok = Structure.validate(swapped)
    assert length(changes) == 2
    assert Enum.map(changes, & &1.slot_ref) |> Enum.sort() == Enum.sort([x.a, x.b])
    assert swapped.volumes == s.volumes
    assert swapped.chapters == s.chapters
    assert swapped.scenes == s.scenes
    [first, second] = directory!(swapped).volumes
    assert {first.slot_ref, first.object_ref} == {x.a, {:volume, x.vb.id}}
    assert {second.slot_ref, second.object_ref} == {x.b, {:volume, x.va.id}}
    assert [b_ch] = first.children
    assert [a_ch] = second.children
    assert b_ch.object_ref == {:chapter, x.cb.id}
    assert a_ch.object_ref == {:chapter, x.ca.id}
    assert [%{object_ref: b_scene}] = b_ch.children
    assert [%{object_ref: a_scene}] = a_ch.children
    assert b_scene == {:scene, x.sb.id}
    assert a_scene == {:scene, x.sa.id}
    assert {b_ch.chapter_seq, a_ch.chapter_seq} == {1, 2}
    assert slot!(swapped, x.a).binding_revision == 2
    assert slot!(swapped, x.c) == slot!(s, x.c)
  end

  test "reserve six chapter positions, fill 1 3 6 then 2; no fake chapters or implicit predecessors" do
    s = blank()
    v = row(s, "卷")
    vol = ref(:volume)
    positions = Enum.map(1..6, fn _ -> ref(:chapter) end)

    s =
      apply!(
        s,
        [{:reserve, vol, {:work, s.work_id}, :first}, {:create_attach, vol, v}] ++
          Enum.map(positions, &{:reserve, &1, {:volume, v.id}, :last})
      )

    assert s.chapters == []
    assert directory!(s).known_chapter_positions == 6
    bases = Map.new(positions, &{&1, slot!(s, &1)})
    [p1, p2, p3, p4, p5, p6] = positions
    c1 = row(s, "第一段")
    c3 = row(s, "第三段")
    c6 = row(s, "终局")
    c2 = row(s, "补写")
    # Adoption order deliberately does not follow reading order.
    next = apply!(s, [{:create_attach, p6, c6}], [bases[p6]])
    next = apply!(next, [{:create_attach, p1, c1}], [bases[p1]])
    next = apply!(next, [{:create_attach, p3, c3}], [bases[p3]])
    assert length(next.chapters) == 3
    [v_dto] = directory!(next).volumes

    assert Enum.map(v_dto.children, &{&1.chapter_seq, &1.occupancy}) ==
             [
               {1, :occupied},
               {2, :empty},
               {3, :occupied},
               {4, :empty},
               {5, :empty},
               {6, :occupied}
             ]

    assert Enum.at(v_dto.children, 5).object_ref == {:chapter, c6.id}
    assert slot!(next, p4) == bases[p4]
    assert slot!(next, p5) == bases[p5]
    filled = apply!(next, [{:create_attach, p2, c2}], [bases[p2]])
    assert length(filled.chapters) == 4
    assert slot!(filled, p6).object_ref == {:chapter, c6.id}
    assert slot!(filled, p6).binding_revision == 2
  end

  test "empty parent slots do not invent child containers and global chapter number is qualified" do
    x = fixture()
    s = x.state
    empty = ref(:volume)
    next = apply!(s, [{:reserve, empty, {:work, s.work_id}, {:before, x.a}}])
    directory = directory!(next)
    [gap, a, b] = directory.volumes
    assert gap.occupancy == :empty and gap.object_ref == nil and gap.children == nil
    assert directory.unknown_volume_positions == 1
    assert directory.known_chapter_positions == 2

    assert Enum.map(a.children ++ b.children, &{&1.chapter_seq, &1.chapter_seq_complete}) ==
             [{1, false}, {2, false}]

    assert {:error, _} = Structure.apply_slots(next, [{:reserve, ref(:chapter), empty, :first}])

    assert {:error, _} =
             Structure.apply_slots(next, [
               {:reserve, ref(:chapter), {:volume, elem(empty, 2)}, :first}
             ])
  end

  test "moving a slot and moving its attachment are distinct, including cross-parent operations" do
    x = fixture()
    s = x.state
    empty = ref(:chapter)
    reserved = apply!(s, [{:reserve, empty, {:volume, x.vb.id}, :last}])
    moved = apply!(reserved, [{:move_slot, x.c, {:volume, x.vb.id}, {:before, x.d}}])
    assert slot!(moved, x.c).owner_ref == {:volume, x.vb.id}
    assert slot!(moved, x.c).object_ref == {:chapter, x.ca.id}
    assert slot!(moved, x.c).binding_revision == 2
    assert slot!(moved, x.e) == slot!(s, x.e)
    [a, b] = directory!(moved).volumes
    assert a.children == []
    assert Enum.map(b.children, & &1.slot_ref) == [x.c, x.d, empty]
    transferred = apply!(moved, [{:move_attachment, x.c, empty}])
    assert slot!(transferred, x.c).object_ref == nil
    assert slot!(transferred, empty).object_ref == {:chapter, x.ca.id}
    assert slot!(transferred, x.e) == slot!(s, x.e)
    assert transferred.chapters == s.chapters
    assert transferred.scenes == s.scenes
    [_, after_b] = directory!(transferred).volumes
    assert Enum.map(after_b.children, & &1.slot_ref) == [x.c, x.d, empty]
    assert [%{object_ref: a_scene}] = List.last(after_b.children).children
    assert a_scene == {:scene, x.sa.id}
  end

  test "scene moves across chapters keep the source and destination content objects unchanged" do
    x = fixture()
    s = x.state
    moved = apply!(s, [{:move_slot, x.e, {:chapter, x.cb.id}, {:after, x.f}}])

    assert moved.volumes == s.volumes and moved.chapters == s.chapters and
             moved.scenes == s.scenes

    assert slot!(moved, x.e).owner_ref == {:chapter, x.cb.id}
    assert slot!(moved, x.e).object_ref == {:scene, x.sa.id}
    [v1, v2] = directory!(moved).volumes
    assert hd(v1.children).children == []

    assert Enum.map(hd(v2.children).children, & &1.object_ref) ==
             [{:scene, x.sb.id}, {:scene, x.sa.id}]
  end

  test "detaching a parent excludes its subtree from the reading tree without deleting any assets" do
    x = fixture()
    s = x.state
    detached = apply!(s, [{:detach, x.a}])

    assert detached.volumes == s.volumes and detached.chapters == s.chapters and
             detached.scenes == s.scenes

    assert slot!(detached, x.c) == slot!(s, x.c)
    assert slot!(detached, x.e) == slot!(s, x.e)
    [empty, b] = directory!(detached).volumes
    assert empty.occupancy == :empty and empty.children == nil
    assert b.object_ref == {:volume, x.vb.id}
    assert directory!(detached).known_chapter_positions == 1
    removed = apply!(detached, [{:remove_slot, x.a}])
    assert {:error, :structure_slot_unavailable} = Structure.slot_binding(removed, x.a)
    assert removed.volumes == s.volumes and removed.chapters == s.chapters
    new = ref(:volume)

    reattached =
      apply!(removed, [
        {:reserve, new, {:work, s.work_id}, :last},
        {:attach, new, {:volume, x.va.id}}
      ])

    [_, a] = directory!(reattached).volumes
    assert a.slot_ref == new
    assert a.object_ref == {:volume, x.va.id}
    assert hd(a.children).slot_ref == x.c
    assert hd(hd(a.children).children).slot_ref == x.e
  end

  test "unrelated renumbering keeps a candidate binding valid, occupancy ABA does not" do
    x = fixture()
    s = x.state
    hole = ref(:chapter)
    reserved = apply!(s, [{:reserve, hole, {:volume, x.va.id}, :last}])
    basis = slot!(reserved, hole)
    front = ref(:chapter)
    renumbered = apply!(reserved, [{:reserve, front, {:volume, x.va.id}, :first}])
    assert slot!(renumbered, hole) == basis
    assert Structure.version(renumbered) != Structure.version(reserved)
    first = row(s, "先采纳")

    assert {:ok, %{next: occupied}} =
             Structure.apply_slots(renumbered, [{:create_attach, hole, first}], [basis])

    assert {:error, :slot_binding_stale} =
             Structure.apply_slots(occupied, [{:create_attach, hole, row(s, "竞争者")}], [basis])

    empty_again = apply!(occupied, [{:detach, hole}])
    assert slot!(empty_again, hole).object_ref == nil
    assert slot!(empty_again, hole).binding_revision == basis.binding_revision + 2

    assert {:error, :slot_binding_stale} =
             Structure.apply_slots(empty_again, [{:create_attach, hole, row(s, "过期候选")}], [basis])

    assert Enum.any?(empty_again.chapters, &(&1.id == first.id))
  end

  test "final change set includes passive order changes, not intermediate mutation revisions" do
    x = fixture()
    s = x.state
    front = ref(:volume)

    assert {:ok, %{next: shifted, slot_changes: changes, created_objects: []}} =
             Structure.apply_slots(s, [{:reserve, front, {:work, s.work_id}, :first}])

    assert length(changes) == 3
    assert Enum.sort(Enum.map(changes, & &1.slot_ref)) == Enum.sort([front, x.a, x.b])
    assert slot!(shifted, x.a) == slot!(s, x.a)
    assert slot!(shifted, x.b) == slot!(s, x.b)

    assert {:ok, %{next: restored, slot_changes: []}} =
             Structure.apply_slots(s, [
               {:swap_attachments, x.a, x.b},
               {:swap_attachments, x.a, x.b}
             ])

    assert Structure.version(restored) == Structure.version(s)
    assert slot!(restored, x.a) == slot!(s, x.a)
    assert slot!(restored, x.b) == slot!(s, x.b)
  end

  test "explicit compound operations reject wrong kind, ownership, duplicates and occupied removal atomically" do
    x = fixture()
    s = x.state
    hole = ref(:chapter)
    volume_hole = ref(:volume)

    state =
      apply!(s, [
        {:reserve, hole, {:volume, x.va.id}, :last},
        {:reserve, volume_hole, {:work, s.work_id}, :last}
      ])

    expected = Structure.version(state)

    for {operation, reason} <- [
          {{:attach, hole, {:chapter, x.ca.id}}, :object_already_attached},
          {{:attach, hole, {:scene, x.sa.id}}, :slot_kind_mismatch},
          {{:move_attachment, x.c, x.d}, :slot_occupied},
          {{:swap_attachments, x.c, hole}, :slot_empty},
          {{:swap_attachments, x.c, volume_hole}, :slot_kind_mismatch},
          {{:swap_attachments, x.c, x.c}, :same_structure_slot},
          {{:remove_slot, x.c}, :slot_occupied},
          {{:move_slot, x.c, {:volume, x.va.id}, {:before, x.c}}, :invalid_structure_position},
          {{:move_slot, x.c, {:volume, x.va.id}, {:after, x.d}}, :invalid_structure_position},
          {{:reserve, hole, {:volume, x.va.id}, :first}, :duplicate_slot_identity},
          {{:reserve, ref(:chapter), {:volume, ID.uuid()}, :last}, :structure_target_unavailable},
          {{:create_attach, hole, Map.put(row(s, "错作品"), :work_id, ID.uuid())},
           :invalid_structure_object},
          {{:create_attach, hole, Map.put(row(s, "旧字段"), :seq, 3)}, :invalid_structure_object}
        ] do
      assert {:error, ^reason} = Structure.apply_slots(state, [operation])
      assert Structure.version(state) == expected
    end

    assert {:error, :slot_occupied} =
             Structure.apply_slots(state, [
               {:create_attach, hole, row(s, "拟创建")},
               {:remove_slot, hole}
             ])

    assert slot!(state, hole).object_ref == nil

    assert {:error, :duplicate_slot_identity} =
             Structure.apply_slots(state, [
               {:remove_slot, hole},
               {:reserve, hole, {:volume, x.va.id}, :first}
             ])
  end

  test "slot and content identity namespaces cannot be mistaken for one another" do
    x = fixture()
    s = x.state
    # Even an identical literal UUID in the two namespaces cannot authorize
    # a slot operation or be treated as a parent content object.
    same_id_slot = {:slot, :volume, x.va.id}
    next = apply!(s, [{:reserve, same_id_slot, {:work, s.work_id}, :last}])

    assert {:error, :structure_slot_unavailable} =
             Structure.slot_binding(next, {:volume, x.va.id})

    assert {:error, :structure_owner_unavailable} =
             Structure.apply_slots(next, [{:reserve, ref(:chapter), same_id_slot, :last}])

    assert {:error, :invalid_structure_operation} = Structure.apply_slots(next, [])

    assert {:error, :invalid_structure_operation} =
             Structure.apply_slots(next, [
               {:reserve, {:chapter, ID.uuid()}, {:volume, x.va.id}, :last}
             ])

    assert {:error, :invalid_structure_position} =
             Structure.apply_slots(next, [
               {:reserve, ref(:volume), {:work, s.work_id}, {:after, {:volume, x.va.id}}}
             ])
  end

  test "complete validation rejects inconsistent persisted relationships" do
    x = fixture()
    s = x.state
    c = Enum.find(s.slots, &({:slot, &1.kind, &1.id} == x.c))

    for invalid <- [
          %{s | slots: [%{c | seq: 9} | Enum.reject(s.slots, &(&1 == c))]},
          %{s | slots: [%{c | owner_id: ID.uuid()} | Enum.reject(s.slots, &(&1 == c))]},
          %{s | slots: [%{c | work_id: ID.uuid()} | Enum.reject(s.slots, &(&1 == c))]},
          %{s | slots: [%{c | object_id: ID.uuid()} | Enum.reject(s.slots, &(&1 == c))]},
          %{s | slots: [%{c | id: ID.uuid(), seq: 2} | s.slots]},
          %{s | slots: [c | s.slots]},
          %{s | chapters: [%{x.ca | status: "ARCHIVED"}, x.cb]},
          %{s | chapters: [Map.put(x.ca, :seq, 1), x.cb]}
        ] do
      assert {:error, :invalid_slot_structure} = Structure.validate(invalid)
    end

    assert :ok = Structure.validate(%{s | slots: Enum.reverse(s.slots)})
    assert Structure.version(%{s | slots: Enum.reverse(s.slots)}) == Structure.version(s)
    renamed = %{s | chapters: [%{x.ca | title: "新名"}, x.cb]}
    assert Structure.version(renamed) == Structure.version(s)
    assert slot!(renamed, x.c) == slot!(s, x.c)
    assert hd(hd(directory!(renamed).volumes).children).title == "新名"
  end
end

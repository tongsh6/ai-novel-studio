defmodule NovelDomain.OutlineTest do
  use ExUnit.Case, async: true
  alias NovelDomain.{Outline, OutlineProposal, StructureProposal, WorkStructure}
  alias NovelFoundation.ID

  defp empty,
    do: %{work_id: ID.uuid(), main_outline: %{}, volumes: [], chapters: [], scenes: [], slots: []}

  defp main(s, fields),
    do: %{"main_outline" => Map.put(fields, "target_ref", Outline.main_ref(s))}

  defp point(content), do: %{"mode" => "create", "content" => content}

  test "working chapter scenes retain creative order without allocating formal identities" do
    plan = %{
      "plot_progress" => "找到药房",
      "scene_plans" => [
        %{"title" => "石桥", "goal" => "寻找线索"},
        %{"title" => "药房", "emotion" => "释然"}
      ]
    }

    assert {:ok, ^plan} = Outline.working_chapter_design(plan)

    assert {:error, :invalid_outline_structure} =
             Outline.working_chapter_design(
               put_in(plan, ["scene_plans"], [%{"title" => "伪造场", "id" => ID.uuid()}])
             )

    assert {:error, :invalid_outline_structure} =
             Outline.working_chapter_design(%{"summary" => nil})
  end

  test "pure design creates durable independent identities without creating chapters" do
    s = empty()

    assert {:ok, p} =
             OutlineProposal.prepare(
               s,
               main(s, %{"synopsis" => "调查线索", "plot_points" => [point("同文"), point("同文")]})
             )

    assert p.next.volumes == []
    assert p.next.chapters == []
    [a, b] = p.next.main_outline["plot_points"]
    refute a["id"] == b["id"]
    assert [%{"target_ref" => ref}] = p.payload["basis"]
    assert ref == Outline.main_ref(s)
    assert {:ok, replay} = OutlineProposal.replay(s, p.payload)
    assert replay.next == p.next

    assert {:ok,
            %{
              owner_ref: ^ref,
              design_state: "present",
              field: "plot_points",
              position: 1,
              node: node
            }} =
             Outline.material(p.next, "plot_point:" <> a["id"])

    assert node["content"] == a["content"]

    assert {:ok, %{design: %{"plot_points" => [first_node, second_node]}}} =
             Outline.material(p.next, ref)

    assert first_node == %{"ref" => "plot_point:" <> a["id"], "content" => a["content"]}
    assert second_node == %{"ref" => "plot_point:" <> b["id"], "content" => b["content"]}
    refute Map.has_key?(first_node, "id")

    edit =
      main(p.next, %{
        "plot_points" => [
          %{
            "mode" => "update",
            "target_ref" => "plot_point:" <> b["id"],
            "content" => "新内容",
            "after_ref" => nil
          }
        ]
      })

    assert {:ok, changed} = OutlineProposal.prepare(p.next, edit)
    assert [%{"id" => b_id, "content" => "新内容"}, ^a] = changed.next.main_outline["plot_points"]
    assert b_id == b["id"]
    assert changed.next.chapters == []
    assert {:error, :outline_basis_stale} = OutlineProposal.replay(changed.next, p.payload)

    remove =
      main(changed.next, %{
        "plot_points" => [%{"mode" => "delete", "target_ref" => "plot_point:" <> b_id}]
      })

    assert {:ok, deleted} = OutlineProposal.prepare(changed.next, remove)
    assert deleted.next.main_outline["plot_points"] == [a]

    assert {:error, :outline_target_unavailable} =
             Outline.material(deleted.next, "plot_point:" <> b_id)
  end

  defp create_ops(kind, owner, key, title, position \\ %{"kind" => "last"}) do
    [
      %{
        "op" => "reserve",
        "kind" => kind,
        "owner_ref" => owner,
        "position" => position,
        "as" => key <> "-slot"
      },
      %{
        "op" => "create_attach",
        "kind" => kind,
        "slot_ref" => "local:" <> key <> "-slot",
        "as" => key,
        "object" => %{"title" => title}
      }
    ]
  end

  defp create_twelve(s) do
    ops =
      create_ops("volume", "work:" <> s.work_id, "v", "第一卷") ++
        Enum.flat_map(1..12, &create_ops("chapter", "local:v", "c#{&1}", "章#{&1}"))

    designs = [
      %{"target_ref" => "local:v", "blueprint" => %{"goal_conflict" => "查清真相"}}
      | Enum.map(1..12, &%{"target_ref" => "local:c#{&1}", "summary" => "计划#{&1}"})
    ]

    OutlineProposal.prepare(s, %{"structure" => %{"operations" => ops}, "designs" => designs})
  end

  defp qualify(payload) do
    payload =
      update_in(
        payload,
        ["basis"],
        &Enum.map(&1, fn item ->
          Map.put(item, "observation_refs", ["observation:fixture"])
        end)
      )

    if Map.has_key?(payload, "structure"),
      do: update_in(payload, ["structure"], &qualify/1),
      else: payload
  end

  test "editing delivered outline fields never redirects a numbered plan to a real chapter" do
    {:ok, fixture} = create_twelve(empty())
    state = fixture.next
    chapters = Enum.map(1..12, &"提纲#{&1}")

    {:ok, plan} =
      OutlineProposal.prepare(
        state,
        main(state, %{
          "synopsis" => "找药",
          "volume_plans" => [%{"mode" => "create", "title" => "计划卷", "chapters" => chapters}]
        })
      )

    payload = qualify(plan.payload)
    path = "main_outline/volume_plans/0/chapters/11"
    assert Enum.any?(OutlineProposal.editable_fields(payload), &(&1["id"] == path))
    assert {:ok, edited} = OutlineProposal.edit_fields(state, payload, %{path => "改第十二条计划"})
    assert edited["basis"] == payload["basis"]
    [old_node] = payload["main_outline"]["volume_plans"]
    [new_node] = edited["main_outline"]["volume_plans"]
    assert old_node["target_ref"] == new_node["target_ref"]
    assert {:ok, result} = OutlineProposal.replay(state, edited)
    assert result.next.chapters == state.chapters
    assert result.next.slots == state.slots
    assert Enum.at(new_node["chapters"], 11) == "改第十二条计划"

    for forbidden <- [
          "basis/0/source_version",
          "main_outline/volume_plans/0/target_ref",
          "preview"
        ] do
      assert {:error, :invalid_design_edit} =
               OutlineProposal.edit_fields(state, payload, %{forbidden => "伪造"})
    end

    assert {:error, :outline_basis_stale} =
             OutlineProposal.edit_fields(result.next, payload, %{path => "过期"})
  end

  test "editing an offered structure title preserves its allocation and refreshes its evidence" do
    state = empty()

    {:ok, plan} =
      StructureProposal.prepare(state, %{
        "operations" => create_ops("volume", "work:" <> state.work_id, "v", "旧卷名")
      })

    payload = qualify(plan.payload)
    path = "operations/1/object/title"
    assert {:ok, edited} = StructureProposal.edit_fields(state, payload, %{path => "新卷名"})
    assert edited["basis"] == payload["basis"]
    [reserve, old_create] = payload["operations"]

    assert [^reserve, %{"object_ref" => object_ref, "object" => %{"title" => "新卷名"}}] =
             edited["operations"]

    assert object_ref == old_create["object_ref"]
    assert edited["preview"] =~ "新卷名"
    assert {:ok, result} = StructureProposal.replay(state, edited)
    assert [%{title: "新卷名"}] = result.next.volumes

    for forbidden <- ["operations/0/owner_ref", "operations/1/object_ref", "preview"] do
      assert {:error, :invalid_design_edit} =
               StructureProposal.edit_fields(state, payload, %{forbidden => "任意"})
    end

    assert {:error, :invalid_design_edit} =
             StructureProposal.edit_fields(state, payload, %{
               "operations/0/position/kind" => "before"
             })
  end

  test "combined edit uses the same structure and design replay without dropping original evidence" do
    state = empty()
    {:ok, plan} = create_twelve(state)
    payload = qualify(plan.payload) |> Map.put("origin", "fixture")

    assert {:ok, edited} =
             OutlineProposal.edit_fields(state, payload, %{
               "structure/operations/1/object/title" => "修改卷名",
               "designs/1/summary" => "修改章纲"
             })

    assert edited["origin"] == "fixture"
    assert edited["basis"] == payload["basis"]
    assert edited["structure"]["basis"] == payload["structure"]["basis"]
    assert {:ok, replay} = OutlineProposal.replay(state, edited)
    assert [%{title: "修改卷名"}] = replay.next.volumes
    assert Enum.find(replay.next.chapters, &(&1.title == "章1")).summary == "修改章纲"
    assert Enum.map(replay.next.chapters, & &1.id) == Enum.map(plan.next.chapters, & &1.id)
    assert replay.next.slots == plan.next.slots
  end

  test "explicit twelve chapter proposal composes one structure mechanism and durable design owners" do
    s = empty()
    assert {:ok, p} = create_twelve(s)
    assert length(p.next.volumes) == 1
    assert length(p.next.chapters) == 12
    assert length(p.next.slots) == 13
    assert {:ok, %{volumes: [%{children: chapters}]}} = WorkStructure.slot_directory(p.next)
    assert Enum.map(chapters, &{&1.chapter_seq, &1.title}) == Enum.map(1..12, &{&1, "章#{&1}"})
    assert p.payload["basis"] == []
    assert length(p.payload["designs"]) == 13
    assert {:ok, replay} = OutlineProposal.replay(s, p.payload)
    assert replay.next == p.next

    c = Enum.at(p.next.chapters, 1)

    edit = %{
      "designs" => [
        %{"target_ref" => "chapter:" <> c.id, "plan_direction" => %{"emotion" => "紧张"}}
      ]
    }

    assert {:ok, revised} = OutlineProposal.prepare(p.next, edit)
    assert revised.next.volumes == p.next.volumes
    assert revised.next.slots == p.next.slots
    assert Enum.at(revised.next.chapters, 1).summary == c.summary
    assert Enum.at(revised.next.chapters, 1).plan_direction["emotion"] == "紧张"
    assert length(revised.changes) == 1
  end

  test "invalid old shapes, unknown fields, forged IDs and invalid anchors do not plan any effect" do
    s = empty()

    for input <- [
          %{"chapters" => "错误"},
          %{"title" => "无操作"},
          main(s, %{"plot_points" => []}),
          main(s, %{
            "plot_points" => [
              %{"mode" => "create", "content" => "伪造", "target_ref" => "plot_point:" <> ID.uuid()}
            ]
          }),
          main(s, %{
            "plot_points" => [
              %{"mode" => "create", "content" => "锚点", "after_ref" => "plot_point:" <> ID.uuid()}
            ]
          }),
          main(s, %{"source_ref" => "artifact:假的"}),
          main(s, %{"synopsis" => "  "})
        ] do
      assert {:error, {_, _}} = OutlineProposal.prepare(s, input)
    end

    assert {:error, :invalid_outline_candidate} =
             OutlineProposal.replay(s, %{"chapters" => "旧格式"})

    assert {:ok, :no_change} = OutlineProposal.prepare(s, main(s, %{"ending" => nil}))
  end

  test "moving and inserting slots preserves existing content design and actual identity" do
    s = empty()
    {:ok, p} = create_twelve(s)
    s = p.next
    [v] = s.volumes
    {:ok, %{volumes: [%{children: [a, b, c, d | _]}]}} = WorkStructure.slot_directory(s)
    owner = "volume:" <> v.id

    ops =
      create_ops("chapter", owner, "new", "群像", %{
        "kind" => "after",
        "anchor_slot_ref" => StructureProposal.wire(b.slot_ref)
      }) ++
        [
          %{
            "op" => "move_slot",
            "slot_ref" => StructureProposal.wire(d.slot_ref),
            "owner_ref" => owner,
            "position" => %{
              "kind" => "before",
              "anchor_slot_ref" => StructureProposal.wire(a.slot_ref)
            }
          }
        ]

    assert {:ok, plan} = OutlineProposal.prepare(s, %{"structure" => %{"operations" => ops}})
    assert plan.changes == []

    assert {:ok, %{volumes: [%{children: [moved, a2, b2, new, c2 | _]}]}} =
             WorkStructure.slot_directory(plan.next)

    assert [moved.object_ref, a2.object_ref, b2.object_ref, c2.object_ref] == [
             d.object_ref,
             a.object_ref,
             b.object_ref,
             c.object_ref
           ]

    assert new.title == "群像"

    for old <- s.chapters do
      assert Enum.find(plan.next.chapters, &(&1.id == old.id)) == old
    end

    assert {:ok, replay} = OutlineProposal.replay(s, plan.payload)
    assert replay.next == plan.next
    assert {:error, _} = OutlineProposal.replay(plan.next, plan.payload)
  end

  test "rename is an object property operation and never changes binding or design source" do
    s = empty()
    {:ok, p} = create_twelve(s)
    s = p.next
    c = hd(s.chapters)
    op = %{"op" => "rename_object", "object_ref" => "chapter:" <> c.id, "title" => "第2章 新标题"}
    assert {:ok, rename} = OutlineProposal.prepare(s, %{"structure" => %{"operations" => [op]}})
    assert rename.changes == []
    assert rename.next.slots == s.slots
    assert WorkStructure.version(rename.next) == WorkStructure.version(s)

    assert [%{"object_ref" => ref, "after" => "第2章 新标题"}] =
             rename.payload["structure"]["updated_objects"]

    assert ref == "chapter:" <> c.id
    assert hd(rename.next.chapters) == %{c | title: "第2章 新标题"}

    assert {:ok, :no_change} =
             OutlineProposal.prepare(s, %{
               "structure" => %{"operations" => [Map.put(op, "title", c.title)]}
             })

    assert {:error, _} =
             OutlineProposal.prepare(s, %{
               "structure" => %{"operations" => [Map.put(op, "title", " ")]}
             })

    assert {:error, _} = OutlineProposal.replay(rename.next, rename.payload)
  end

  test "design follows the actual object even after moving or detaching its slot" do
    s = empty()
    {:ok, p} = create_twelve(s)
    s = p.next
    c = hd(s.chapters)
    ref = "chapter:" <> c.id

    {:ok, plan} =
      OutlineProposal.prepare(s, %{"designs" => [%{"target_ref" => ref, "summary" => "调整剧情"}]})

    slot = Enum.find(s.slots, &(&1.kind == :chapter and &1.object_id == c.id))

    assert {:ok, %{next: detached}} =
             WorkStructure.apply_slots(s, [{:detach, {:slot, :chapter, slot.id}}])

    assert Outline.owner_version(s, ref) == Outline.owner_version(detached, ref)
    assert {:ok, replay} = OutlineProposal.replay(detached, plan.payload)
    assert Enum.find(replay.next.chapters, &(&1.id == c.id)).summary == "调整剧情"
    assert replay.next.slots == detached.slots

    assert {:error, _} =
             OutlineProposal.prepare(s, %{
               "volumes" => [%{"mode" => "create", "seq" => 1, "title" => "旧入口"}]
             })
  end

  test "real source version distinguishes A-B-A and ignores unrelated chapter mission/prose state" do
    s = empty()
    a = %{s | main_outline: %{"synopsis" => "A", "source_ref" => "artifact:a"}}
    assert {:ok, pending} = OutlineProposal.prepare(a, main(a, %{"synopsis" => "C"}))
    restored = %{a | main_outline: %{"synopsis" => "A", "source_ref" => "artifact:new-a"}}
    assert {:error, :outline_basis_stale} = OutlineProposal.replay(restored, pending.payload)

    {:ok, p} = create_twelve(s)
    s = p.next
    c = hd(s.chapters)
    cid = c.id
    c = %{c | plan_direction: %{"emotion" => "紧张"}}
    s = %{s | chapters: [c | tl(s.chapters)]}

    next = %{
      s
      | chapters: [
          %{
            c
            | status: "COMPLETED",
              plan_direction: Map.put(c.plan_direction, "chapter_mission", %{"x" => 1})
          }
          | tl(s.chapters)
        ]
    }

    assert WorkStructure.version(s) == WorkStructure.version(next)

    assert Outline.owner_version(s, "chapter:" <> cid) ==
             Outline.owner_version(next, "chapter:" <> cid)
  end
end

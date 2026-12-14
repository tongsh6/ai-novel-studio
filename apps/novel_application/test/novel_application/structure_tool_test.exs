defmodule NovelApplication.StructureToolTest do
  use ExUnit.Case, async: true

  alias NovelApplication.{AgentTools, StructureTool, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Observation
  alias NovelDomain.{StructureProposal, WorkStructure}
  alias NovelFoundation.ID

  defp blank, do: %{work_id: ID.uuid(), slots: [], volumes: [], chapters: [], scenes: []}
  defp row(s, title), do: %{id: ID.uuid(), work_id: s.work_id, title: title, status: "PLANNED"}
  defp slot(kind), do: {:slot, kind, ID.uuid()}
  defp wire(ref), do: StructureProposal.wire(ref)

  defp apply!(state, ops) do
    assert {:ok, plan} = WorkStructure.apply_slots(state, ops)
    plan.next
  end

  defp fixture do
    s = blank()
    v = row(s, "卷甲")
    volume = slot(:volume)
    a = slot(:chapter)
    b = slot(:chapter)

    state =
      apply!(s, [
        {:reserve, volume, {:work, s.work_id}, :last},
        {:create_attach, volume, v},
        {:reserve, a, {:volume, v.id}, :last},
        {:reserve, b, {:volume, v.id}, :last}
      ])

    %{state: state, volume: volume, v: v, a: a, b: b}
  end

  defp fill(ref, title),
    do: %{
      "operations" => [
        %{
          "op" => "create_attach",
          "kind" => "chapter",
          "slot_ref" => wire(ref),
          "object" => %{"title" => title}
        }
      ]
    }

  defp prose_candidate(state, chapter_slot, title, body) do
    structure = %{
      "operations" => [
        %{
          "op" => "create_attach",
          "kind" => "chapter",
          "slot_ref" => wire(chapter_slot),
          "object" => %{"title" => title},
          "as" => "ch"
        },
        %{
          "op" => "reserve",
          "kind" => "scene",
          "owner_ref" => "local:ch",
          "position" => %{"kind" => "first"},
          "as" => "ss"
        },
        %{
          "op" => "create_attach",
          "kind" => "scene",
          "slot_ref" => "local:ss",
          "object" => %{"title" => "开场"},
          "as" => "scene"
        }
      ]
    }

    args = %{
      "mode" => "create",
      "chapter_ref" => "local:ch",
      "scene_ref" => "local:scene",
      "body" => body,
      "structure" => structure
    }

    assert {:ok, planned} = StructureTool.prepare_snapshot(state, structure, request(state, nil))
    assert {:ok, payload} = NovelDomain.ProseCreation.prepare(state, args, planned, nil)
    assert NovelDomain.ProseCreation.plan?(payload)
    assert payload["structure"]["operations"] != structure["operations"]
    payload
  end

  test "independent first-prose proposals create real chapter and scene identities in either adoption order" do
    x = fixture()
    first = prose_candidate(x.state, x.a, "开端", "船过渡口。")
    second = prose_candidate(x.state, x.b, "结局", "雨停了。")
    refute first["chapter_id"] == second["chapter_id"]
    refute first["scene_id"] == second["scene_id"]
    assert x.state.chapters == [] and x.state.scenes == []
    assert {:ok, p2} = StructureProposal.replay(x.state, second["structure"])
    assert :ok = NovelDomain.ProseCreation.verify_target(p2.next, second)
    assert {:ok, p1} = StructureProposal.replay(p2.next, first["structure"])
    assert :ok = NovelDomain.ProseCreation.verify_target(p1.next, first)
    assert :ok = NovelDomain.ProseCreation.verify_target(p1.next, second)
    assert {:ok, %{volumes: [%{children: [a, b]}]}} = WorkStructure.slot_directory(p1.next)
    assert a.object_ref == {:chapter, first["chapter_id"]}
    assert b.object_ref == {:chapter, second["chapter_id"]}
    assert [%{object_ref: {:scene, scene_id}}] = b.children
    assert scene_id == second["scene_id"]

    assert {:error, :structure_basis_stale} =
             StructureProposal.replay(p1.next, second["structure"])

    assert {:error, :invalid_prose_create} =
             NovelDomain.ProseCreation.verify_target(p1.next, %{
               "mode" => "create",
               "chapter_seq" => 2
             })
  end

  test "first prose into an existing scene requires its actual empty source, and moving the scene invalidates the target" do
    x = fixture()
    p = prose_candidate(x.state, x.a, "第一章", "正文")
    assert {:ok, materialized} = StructureProposal.replay(x.state, p["structure"])
    state = materialized.next
    ch = p["chapter_id"]
    scene = p["scene_id"]

    assert {:ok, %{chapters: [prior]}} =
             NovelPersistence.ReadingProjectionRepo.project(state, %{}, "作品")

    args = %{
      "mode" => "create",
      "chapter_ref" => "chapter:" <> ch,
      "scene_ref" => "scene:" <> scene,
      "base_hash" => prior.base_hash,
      "body" => "原始正文"
    }

    assert {:ok, candidate} = NovelDomain.ProseCreation.prepare(state, args, nil, prior)
    assert :ok = NovelDomain.ProseCreation.verify_target(state, candidate)

    assert {:error, :stale_prose_base} =
             NovelDomain.ProseCreation.prepare(
               state,
               Map.put(args, "base_hash", "stale"),
               nil,
               prior
             )

    draft = %{
      id: ID.uuid(),
      scene_id: scene,
      revision: 1,
      document: NovelDomain.ProseDocument.from_text("已有正文")
    }

    assert {:ok, %{chapters: [occupied]}} =
             NovelPersistence.ReadingProjectionRepo.project(state, %{scene => draft}, "作品")

    assert {:error, :stale_prose_base} =
             NovelDomain.ProseCreation.prepare(
               state,
               Map.put(args, "base_hash", occupied.base_hash),
               nil,
               occupied
             )

    slot_row = Enum.find(state.slots, &(&1.kind == :scene and &1.object_id == scene))
    detached = apply!(state, [{:detach, {:slot, :scene, slot_row.id}}])

    assert {:error, :invalid_prose_target} =
             NovelDomain.ProseCreation.verify_target(detached, candidate)
  end

  defp request(state, target, opts \\ []) do
    {:ok, page} = WorkArchiveService.structure_page(state, target, 0)
    returned = Keyword.get(opts, :returned, page.returned)
    facts = Enum.take(page.facts, returned)
    call = "read-structure"
    version = Keyword.get(opts, :version, page.source_version)
    facet = Keyword.get(opts, :facet, "structure")

    observation =
      RequestIR.observation_block(call, %{
        status: if(returned == page.total, do: "ok", else: "partial"),
        source_refs: Enum.map(facts, &Map.take(&1, ["ref", "material_version"])),
        versions: Observation.version_binding(call, version),
        coverage: %{
          "kind" => "archive_fact_range",
          "offset" => 0,
          "returned" => returned,
          "total" => page.total
        },
        content: %{
          "tool" => "read_archive",
          "facet" => facet,
          "target_ref" => target,
          "facts" => facts
        }
      })

    tools = AgentTools.specs()

    source =
      RequestIR.new(%{
        run: %{
          run_id: "structure-run",
          work_id: Keyword.get(opts, :work_id, state.work_id),
          goal: %{text: "结构调整"}
        },
        system: RequestIR.system_envelope(instructions: "按真实结构操作", run_role: "creation_run"),
        messages: [
          RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
          RequestIR.message(:user, :author, [RequestIR.text_block("调整结构")]),
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(
              "read_archive",
              %{"facet" => facet, "target_ref" => target},
              call,
              "read_archive/v11"
            )
          ]),
          RequestIR.message(:tool, :tool_result, [observation])
        ],
        tools: tools
      })

    assert {:ok, actual} = RequestIR.select_supply(source)
    actual
  end

  test "ten prose candidates share a delivered reservation without materializing or chaining it" do
    x = fixture()
    state = x.state

    parent_args = %{
      "operations" =>
        Enum.map(3..12, fn _ ->
          %{
            "op" => "reserve",
            "kind" => "chapter",
            "owner_ref" => wire({:volume, x.v.id}),
            "position" => %{"kind" => "last"}
          }
        end)
    }

    assert {:ok, parent} = StructureTool.prepare_snapshot(state, parent_args, request(state, nil))

    entry = %{
      "artifact_id" => "reservation",
      "artifact_type" => "structure",
      "adoption_status" => "TENTATIVE",
      "source_session_id" => "session",
      "source_turn_ref" => "turn",
      "source_tool_result_ref" => "reserve-call",
      "payload" => parent.payload
    }

    source = request(state, nil)

    run =
      Map.merge(source.run, %{
        session_id: "session",
        workspace_id: state.work_id,
        parent_turn_ref: "turn"
      })

    receipt =
      RequestIR.observation_block("reserve-call", %{
        status: "ok",
        source_refs: [%{ref: "artifact:reservation"}],
        content: %{
          "material_kind" => "proposal_receipt",
          "artifact_type" => "structure",
          "artifact_id" => "reservation",
          "status" => "tentative_created",
          "structure_changes" => parent.payload["structure_changes"]
        }
      })

    messages =
      source.messages ++
        [
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(
              "propose_structure",
              parent_args,
              "reserve-call",
              "propose_structure/v2"
            )
          ]),
          RequestIR.message(:tool, :tool_result, [receipt])
        ]

    source = %{
      source
      | run: run,
        messages: NovelCommon.RequestIR.MessageCoverage.annotate(messages, run)
    }

    assert {:ok, supplied} = RequestIR.select_supply(source)

    new_slots =
      parent.payload["structure_changes"]
      |> Enum.filter(&is_nil(&1["before"]))
      |> Enum.sort_by(&get_in(&1, ["after", "seq"]))

    args_for = fn slot_ref, title ->
      %{
        "mode" => "create",
        "reservation_ref" => "artifact:reservation",
        "chapter_ref" => "local:chapter",
        "scene_ref" => "local:scene",
        "body" => "正文 " <> title,
        "structure" => %{
          "operations" => [
            %{
              "op" => "create_attach",
              "kind" => "chapter",
              "slot_ref" => slot_ref,
              "object" => %{"title" => title},
              "as" => "chapter"
            },
            %{
              "op" => "reserve",
              "kind" => "scene",
              "owner_ref" => "local:chapter",
              "position" => %{"kind" => "first"},
              "as" => "scene-slot"
            },
            %{
              "op" => "create_attach",
              "kind" => "scene",
              "slot_ref" => "local:scene-slot",
              "object" => %{"title" => "场"},
              "as" => "scene"
            }
          ]
        }
      }
    end

    assert length(new_slots) == 10

    children =
      Enum.map(Enum.with_index(new_slots, 3), fn {change, n} ->
        assert {:ok, payload} =
                 NovelApplication.ProseCreationTool.prepare_reserved_snapshot(
                   state,
                   args_for.(change["slot_ref"], "章#{n}"),
                   entry,
                   supplied
                 )

        assert NovelDomain.ProseCreation.qualified_plan?(payload)
        assert {:ok, current} = NovelDomain.ProseCandidate.build(payload, [])
        assert NovelDomain.ProseCandidate.qualified?(current)

        refute NovelDomain.ProseCandidate.qualified?(
                 Map.put(current, "schema_version", "prose-candidate/v2")
               )

        assert payload["reservation_ref"] == "artifact:reservation"
        assert payload["reservation_observation_ref"] == "observation:reserve-call"
        assert {:error, _} = StructureProposal.replay(state, current["structure"])
        current
      end)

    assert length(Enum.uniq_by(children, & &1["chapter_id"])) == 10
    assert length(Enum.uniq_by(children, & &1["scene_id"])) == 10
    assert state.chapters == [] and state.scenes == []
    assert {:ok, actual_parent} = StructureProposal.replay(state, entry["payload"])
    assert actual_parent.next.chapters == []

    final =
      Enum.reduce(Enum.reverse(children), actual_parent.next, fn p, current ->
        assert {:ok, applied} = StructureProposal.replay(current, p["structure"])
        assert :ok = NovelDomain.ProseCreation.verify_target(applied.next, p)
        applied.next
      end)

    assert {:ok, %{volumes: [%{children: positions}]}} = WorkStructure.slot_directory(final)
    assert Enum.map(positions, & &1.title) == [nil, nil | Enum.map(3..12, &"章#{&1}")]
    assert length(final.chapters) == 10 and length(final.scenes) == 10

    first_args = args_for.(hd(new_slots)["slot_ref"], "章3")

    assert {:error, :structure_reservation_read_required} =
             NovelApplication.ProseCreationTool.prepare_reserved_snapshot(
               state,
               first_args,
               entry,
               request(state, nil)
             )

    assert {:error, :structure_reservation_read_required} =
             NovelApplication.ProseCreationTool.prepare_reserved_snapshot(
               state,
               first_args,
               Map.put(entry, "source_tool_result_ref", "other-call"),
               supplied
             )

    assert {:error, :structure_reservation_not_pending_read_current} =
             NovelApplication.ProseCreationTool.prepare_reserved_snapshot(
               state,
               first_args,
               Map.put(entry, "adoption_status", "DISCARDED"),
               supplied
             )

    assert {:error, :invalid_reserved_prose_target} =
             NovelApplication.ProseCreationTool.prepare_reserved_snapshot(
               state,
               args_for.(wire(x.a), "旧空位"),
               entry,
               supplied
             )
  end

  test "compound structure proposal allocates durable local slot and content identities once" do
    s = blank()

    args = %{
      "operations" => [
        %{
          "op" => "reserve",
          "kind" => "volume",
          "owner_ref" => wire({:work, s.work_id}),
          "position" => %{"kind" => "first"},
          "as" => "vslot"
        },
        %{
          "op" => "create_attach",
          "kind" => "volume",
          "slot_ref" => "local:vslot",
          "object" => %{"title" => "新卷"},
          "as" => "vol"
        },
        %{
          "op" => "reserve",
          "kind" => "chapter",
          "owner_ref" => "local:vol",
          "position" => %{"kind" => "first"},
          "as" => "cslot"
        },
        %{
          "op" => "create_attach",
          "kind" => "chapter",
          "slot_ref" => "local:cslot",
          "object" => %{"title" => "新章"},
          "as" => "ch"
        },
        %{
          "op" => "reserve",
          "kind" => "scene",
          "owner_ref" => "local:ch",
          "position" => %{"kind" => "first"},
          "as" => "sslot"
        },
        %{
          "op" => "create_attach",
          "kind" => "scene",
          "slot_ref" => "local:sslot",
          "object" => %{"title" => "新场"},
          "as" => "sc"
        }
      ]
    }

    assert {:ok, plan} = StructureTool.prepare_snapshot(s, args, request(s, nil))
    assert s.slots == [] and s.volumes == [] and s.chapters == [] and s.scenes == []
    assert StructureProposal.qualified_candidate?(plan.payload)
    assert length(plan.payload["created_objects"]) == 3
    assert length(plan.payload["structure_changes"]) == 3

    # A genuinely empty work can deliver its first scene atomically using
    # the same typed proposal; no preliminary adopted volume or chapter.
    prose = %{
      "mode" => "create",
      "chapter_ref" => "local:ch",
      "scene_ref" => "local:sc",
      "structure" => args,
      "body" => "他扶住那块凸砖。"
    }

    assert {:ok, first} = NovelDomain.ProseCreation.prepare(s, prose, plan, nil)
    assert first["chapter_title"] == "新章"
    assert first["scene_title"] == "新场"
    assert :ok = NovelDomain.ProseCreation.verify_target(plan.next, first)

    # The actual failure shape: request a chapter directly beneath the work.
    wrong_owner = put_in(args, ["operations", Access.at(0), "kind"], "chapter")

    assert {:error, {:structure_kind_mismatch, %{requested: "chapter", actual: "volume"}}} =
             StructureProposal.prepare(s, wrong_owner)

    wrong_object = put_in(args, ["operations", Access.at(1), "kind"], "chapter")

    assert {:error, {:structure_kind_mismatch, %{requested: "chapter", actual: "volume"}}} =
             StructureProposal.prepare(s, wrong_object)

    untyped = update_in(args, ["operations", Access.at(0)], &Map.delete(&1, "kind"))
    assert {:error, :invalid_structure_input} = StructureProposal.prepare(s, untyped)

    # No silent rewrite of the intent and no duplicate type in persisted facts.
    assert Enum.all?(plan.payload["operations"], &(not Map.has_key?(&1, "kind")))

    assert Enum.all?(
             plan.payload["basis"],
             &(&1["observation_refs"] == ["observation:read-structure"])
           )

    assert Jason.encode!(plan.payload) |> Jason.decode!() == plan.payload
    assert {:ok, replay} = StructureProposal.replay(s, plan.payload)
    assert replay.next == plan.next
    assert {:ok, %{volumes: [v]}} = WorkStructure.slot_directory(replay.next)
    assert [%{title: "新章", children: [%{title: "新场"}]}] = v.children
    assert v.title == "新卷"
    assert {:error, _} = StructureProposal.replay(replay.next, plan.payload)
    assert {:error, :structure_scope_mismatch} = StructureProposal.replay(blank(), plan.payload)

    assert {:error, _} =
             StructureProposal.prepare(
               s,
               put_in(args, ["operations", Access.at(1), "object_ref"], "volume:#{ID.uuid()}")
             )

    assert {:error, _} =
             StructureProposal.prepare(
               s,
               put_in(args, ["operations", Access.at(1), "slot_ref"], "local:missing")
             )
  end

  test "actual selector and version qualify a fill, while absent partial wrong-work or stale reads do not" do
    x = fixture()
    s = x.state
    ref = wire(x.b)
    args = fill(x.b, "终局")
    assert {:ok, page} = WorkArchiveService.structure_page(s, ref, 0)

    assert [
             %{
               "ref" => ^ref,
               "data" => %{
                 "slot_ref" => ^ref,
                 "object_ref" => nil,
                 "occupancy" => "empty",
                 "chapter_seq" => 2
               }
             }
           ] = page.facts

    assert {:error, {:structure_read_required, ^ref}} =
             StructureTool.prepare_snapshot(s, args, nil)

    for bad <- [
          request(s, wire(x.a)),
          request(s, ref, returned: 0),
          request(s, nil, returned: 1),
          request(s, ref, version: "old"),
          request(s, ref, work_id: ID.uuid()),
          request(s, ref, facet: "outline")
        ] do
      assert {:error, {:structure_read_required, ^ref}} =
               StructureTool.prepare_snapshot(s, args, bad)
    end

    assert {:ok, plan} = StructureTool.prepare_snapshot(s, args, request(s, ref))

    assert [
             %{
               "kind" => "binding",
               "target_ref" => ^ref,
               "observation_refs" => ["observation:read-structure"]
             }
           ] =
             plan.payload["basis"]

    assert {:ok, _} = StructureProposal.replay(s, plan.payload)

    assert {:error, :structure_target_unavailable} =
             WorkArchiveService.structure_page(s, wire(slot(:chapter)), 0)
  end

  test "independent fill candidates can survive passive renumbering and other slot adoption but not occupancy ABA" do
    x = fixture()
    s = x.state
    {:ok, first} = StructureTool.prepare_snapshot(s, fill(x.a, "第一段"), request(s, wire(x.a)))
    {:ok, second} = StructureTool.prepare_snapshot(s, fill(x.b, "第二段"), request(s, wire(x.b)))
    front = slot(:chapter)
    shifted = apply!(s, [{:reserve, front, {:volume, x.v.id}, :first}])
    assert {:ok, applied_second} = StructureProposal.replay(shifted, second.payload)
    assert {:ok, applied_first} = StructureProposal.replay(applied_second.next, first.payload)

    assert {:ok, %{volumes: [%{children: children}]}} =
             WorkStructure.slot_directory(applied_first.next)

    assert Enum.map(children, &{&1.chapter_seq, &1.title}) == [{1, nil}, {2, "第一段"}, {3, "第二段"}]

    assert {:error, :structure_basis_stale} =
             StructureProposal.replay(applied_second.next, second.payload)

    aba = apply!(applied_second.next, [{:detach, x.b}])
    assert {:error, :structure_basis_stale} = StructureProposal.replay(aba, second.payload)
    detached_parent = apply!(s, [{:detach, x.volume}])

    assert {:error, :structure_basis_stale} =
             StructureProposal.replay(detached_parent, first.payload)

    committed_effect = StructureProposal.effect(shifted, applied_second)
    assert Jason.encode!(committed_effect) =~ "第3章"
    assert committed_effect.structure_changes != second.payload["structure_changes"]
  end

  test "reserve and move bind actual affected owner order; a changed ordering cannot be reinterpreted" do
    x = fixture()
    s = x.state
    target = wire({:volume, x.v.id})

    args = %{
      "operations" => [
        %{
          "op" => "reserve",
          "kind" => "chapter",
          "owner_ref" => target,
          "position" => %{"kind" => "after", "anchor_slot_ref" => wire(x.a)}
        }
      ]
    }

    assert {:error, {:structure_read_required, _}} =
             StructureTool.prepare_snapshot(s, args, request(s, wire(x.a)))

    assert {:ok, plan} = StructureTool.prepare_snapshot(s, args, request(s, nil))
    changed = apply!(s, [{:move_slot, x.b, {:volume, x.v.id}, :first}])
    assert {:error, :structure_basis_stale} = StructureProposal.replay(changed, plan.payload)

    assert {:error, _} =
             StructureProposal.prepare(s, %{
               "operations" => [
                 %{
                   "op" => "reserve",
                   "kind" => "chapter",
                   "owner_ref" => target,
                   "position" => %{"kind" => "first"},
                   "seq" => 7
                 }
               ]
             })
  end

  test "detached assets remain real readable structure material, not current occupied positions" do
    x = fixture()
    s = apply!(x.state, [{:detach, x.volume}])
    {:ok, page} = WorkArchiveService.structure_page(s, wire({:volume, x.v.id}), 0)

    assert Enum.any?(
             page.facts,
             &(&1["ref"] == wire({:volume, x.v.id}) and &1["data"]["reachable"] == false)
           )

    assert Enum.any?(
             page.facts,
             &(&1["ref"] == wire(x.a) and &1["data"]["occupancy"] == "empty" and
                 &1["data"]["reachable"] == false)
           )

    assert {:ok, root} = WorkArchiveService.structure_page(s, wire(x.volume), 0)

    assert [%{"data" => %{"occupancy" => "empty", "object_ref" => nil, "reachable" => true}}] =
             root.facts
  end

  test "actual provider catalogue exposes the unified structure contract, undeclared calls cannot dispatch" do
    x = fixture()
    context = %{work_id: x.state.work_id, turn_id: "turn"}
    assert Enum.count(AgentTools.specs(), &(&1.name == "propose_structure")) == 1

    assert %{
             schema_version: "read_archive/v11",
             input_schema: %{"properties" => %{"facet" => %{"enum" => facets}}}
           } =
             Enum.find(AgentTools.specs(), &(&1.name == "read_archive"))

    assert "structure" in facets and "chapters" in facets and "later" in facets

    assert %{
             artifact: nil,
             observation: %{status: "unavailable", content: %{"error_code" => "unknown_tool"}}
           } =
             AgentTools.execute("propose_structure", fill(x.a, "候选"), "call-new", context)

    assert %{
             artifact: nil,
             observation: %{status: "unavailable", content: %{"error_code" => "unknown_tool"}}
           } =
             AgentTools.execute("read_archive", %{"facet" => "structure"}, "call-read", context)

    assert %{
             artifact: nil,
             observation: %{
               status: "unavailable",
               content: %{"error_code" => "structure_source_required"}
             }
           } =
             AgentTools.execute(
               "register_author_content",
               %{"artifact_type" => "structure", "payload" => %{}},
               "call-register",
               context
             )
  end

  test "a revision keeps the actual original creation plan and only one alternative can materialize" do
    alias NovelApplication.ProseTool
    alias NovelDomain.{ProseCandidate, ProseCreation}
    alias NovelCommon.RequestIR.MessageCoverage

    x = fixture()
    original = "前文。\r\n今日归来。\r\n结尾。"
    plan = prose_candidate(x.state, x.a, "归来", original)
    assert {:ok, payload} = ProseCandidate.build(Map.put(plan, "observation_refs", []), [])

    entry = %{
      "artifact_id" => "pending",
      "artifact_type" => "prose_fragment",
      "adoption_status" => "TENTATIVE",
      "work_id" => x.state.work_id,
      "source_session_id" => "session",
      "source_turn_ref" => "earlier-turn",
      "source_tool_result_ref" => "earlier-call",
      "title" => "归来",
      "payload" => payload
    }

    assert {:ok, observation} = ProseTool.candidate_observation(entry, "candidate-read", 0)

    input = %{
      "mode" => "revise_candidate_segments",
      "candidate_ref" => "artifact:pending",
      "candidate_base_hash" => observation.content["base_hash"],
      "used_materials" => [],
      "items" => [
        %{"operation" => "replace_text", "target_segment_refs" => ["t2"], "body" => "次日归来。"}
      ]
    }

    source = request(x.state, nil)

    run =
      Map.merge(source.run, %{
        session_id: "session",
        workspace_id: x.state.work_id,
        parent_turn_ref: "turn"
      })

    messages =
      source.messages ++
        [
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(
              "read_prose_candidate",
              %{"candidate_ref" => "artifact:pending"},
              "candidate-read",
              "read_prose_candidate/v3"
            )
          ]),
          RequestIR.message(:tool, :tool_result, [
            RequestIR.observation_block("candidate-read", observation)
          ])
        ]

    source = %{source | run: run, messages: MessageCoverage.annotate(messages, run)}
    assert {:ok, supplied} = RequestIR.select_supply(source)
    assert {:ok, revised} = ProseTool.prepare_candidate_revision(input, entry, supplied, [])
    assert revised["body"] == "前文。\r\n次日归来。\r\n结尾。"
    assert revised["revision_of"]["artifact_ref"] == "artifact:pending"
    assert revised["revision_of"]["observation_refs"] == ["observation:candidate-read"]
    assert Map.drop(revised, ["body", "revision_of"]) == Map.delete(payload, "body")
    assert x.state.chapters == [] and x.state.scenes == []

    for {chosen, other} <- [{payload, revised}, {revised, payload}] do
      assert {:ok, committed} = StructureProposal.replay(x.state, chosen["structure"])
      assert :ok = ProseCreation.verify_target(committed.next, chosen)

      assert {:error, _} =
               ProseCreation.current_base(
                 committed.next,
                 other["chapter_id"],
                 other["scene_id"],
                 other["base_hash"],
                 nil
               )

      assert {:error, _} = StructureProposal.replay(committed.next, other["structure"])
    end
  end
end

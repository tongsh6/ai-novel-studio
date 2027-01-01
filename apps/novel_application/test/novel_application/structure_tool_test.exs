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
      RequestIR.Observation.block(call, %{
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
          goal: Keyword.get(opts, :goal, %{text: "结构调整"})
        },
        system: RequestIR.system_envelope("按真实结构操作"),
        messages: [
          RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
          RequestIR.message(:user, :author, [RequestIR.text_block("调整结构")]),
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(
              "read_archive",
              %{"facet" => facet, "target_ref" => target},
              call,
              "read_archive/v12"
            )
          ]),
          RequestIR.message(:tool, :tool_result, [observation])
        ],
        tools: tools
      })

    assert {:ok, actual} = RequestIR.Transcript.select_supply(source)
    actual
  end

  defp single(state, target, opts \\ []) do
    args = %{"mode" => "create", "body" => "他把缆绳又绕了一圈。", "target" => target}
    NovelApplication.ProseCreationTool.prepare_snapshot(state, args, request(state, nil, opts))
  end

  defp open_book do
    %{"kind" => "opening", "volume_title" => "夜航", "chapter_title" => "空票", "scene_title" => "船头"}
  end

  test "chapter-level creation resolves chapter 27 without reading all underlying structure and retains the real transaction basis" do
    {:ok, opening} = single(blank = blank(), open_book())
    {:ok, %{next: state}} = StructureProposal.replay(blank, opening["structure"])
    [volume] = state.volumes

    state =
      Enum.reduce(2..26, state, fn seq, acc ->
        c = row(acc, "章#{seq}")
        sc = row(acc, "场#{seq}")
        cs = slot(:chapter)
        ss = slot(:scene)

        apply!(acc, [
          {:reserve, cs, {:volume, volume.id}, :last},
          {:create_attach, cs, c},
          {:reserve, ss, {:chapter, c.id}, :first},
          {:create_attach, ss, sc}
        ])
      end)

    goal = %{text: "写第27章，前26章不动", source_ref: "author_input:next", version: 1}
    actual = request(state, nil, returned: 1, goal: goal)
    assert [spec] = NovelApplication.ProseInput.supply(actual, [])
    assert spec.input_schema["properties"]["mode"]["enum"] == ["create"]

    assert Enum.any?(
             spec.input_schema["properties"]["target"]["anyOf"],
             &(&1["properties"]["kind"]["enum"] == ["chapter_seq"])
           )

    target = %{"kind" => "chapter_seq", "chapter_seq" => 27, "chapter_title" => "灰墙巷"}
    args = %{"mode" => "create", "target" => target, "body" => "她独自走向渡口。"}

    wire_args =
      Map.merge(args, %{
        "purpose" => "deliver",
        "request_confirmation" => false,
        "used_materials" => []
      })

    wire_call = %{name: "propose_prose", call_id: "direct-new-chapter", arguments: wire_args}
    assert AgentTools.rejected_calls(%{actual | tools: [spec]}, [wire_call]) == %{}

    assert {:ok, delivered, nil} =
             NovelApplication.ProseInput.delivery(wire_args, %{actual | tools: [spec]})

    assert delivered == Map.put(args, "used_materials", [])

    assert {:ok, payload} =
             NovelApplication.ProseCreationTool.prepare_snapshot(state, args, actual)

    assert payload["chapter_seq"] == 27 and payload["expected_chapter_seq"] == 27
    assert payload["chapter_target"]["kind"] == "after_chapter"
    assert length(state.chapters) == 26
    assert NovelDomain.ProseCreation.qualified_plan?(payload)
    refute StructureProposal.qualified_candidate?(payload["structure"])
    assert StructureProposal.qualified_candidate?(payload["structure"], :prose_creation)
    assert Enum.all?(payload["structure"]["basis"], &(not Map.has_key?(&1, "observation_refs")))

    assert {:ok, %{next: after_write}} = StructureProposal.replay(state, payload["structure"])
    assert :ok = NovelDomain.ProseCreation.verify_target(after_write, payload)
    assert length(after_write.chapters) == 27
    assert Enum.all?(state.chapters, &(&1 in after_write.chapters))
    assert Enum.all?(state.scenes, &(&1 in after_write.scenes))

    assert {:error, :structure_basis_stale} =
             StructureProposal.replay(after_write, payload["structure"])

    assert {:error, :chapter_position_changed} =
             NovelApplication.ProseCreationTool.prepare_snapshot(
               state,
               put_in(args["target"]["chapter_seq"], 28),
               actual
             )

    assert {:ok, position} =
             NovelApplication.ProseCreationTool.select_position_snapshot(
               state,
               Map.drop(target, ~w(chapter_title volume_title)),
               actual,
               "next-position"
             )

    assert position["position_label"] == "第27章"
    assert position["title"] == nil

    assert position["structure_signature"] ==
             NovelApplication.ProseCreationTool.structure_signature(payload["structure"])

    assert position["chapter_target"] ==
             NovelDomain.ProseCreation.chapter_target_identity(payload["chapter_target"])

    selection_args = %{
      "facet" => "chapters",
      "for_operation" => "propose_prose",
      "chapter_target" => Map.drop(target, ~w(chapter_title volume_title))
    }

    observed =
      RequestIR.Observation.block("next-position", %{
        status: "ok",
        source_refs: [],
        versions: Observation.version_binding("next-position", "v"),
        content: %{
          "material_kind" => "chapter_position_target",
          "creation_target" => position,
          "summary" => "已核定拟写第27章，未交稿。"
        }
      })

    messages =
      actual.messages ++
        [
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(
              "read_archive",
              selection_args,
              "next-position",
              "read_archive/v18"
            )
          ]),
          RequestIR.message(:tool, :tool_result, [observed])
        ]

    source = %{
      actual
      | supply: nil,
        messages: RequestIR.MessageCoverage.annotate(messages, actual.run)
    }

    assert {:ok, selected} = RequestIR.Transcript.select_supply(source)
    assert NovelApplication.SessionHistory.supplied_creation_target(source, selected) == position
    assert {:ok, _} = NovelApplication.ProseTool.bind_prose_position(payload, selected)
    wrong = %{"mode" => "append", "chapter_id" => opening["chapter_id"]}

    assert {:error, {:prose_target_conflict, _}} =
             NovelApplication.ProseTool.bind_prose_position(wrong, selected)

    wrong_work = request(state, nil, returned: 1, goal: goal, work_id: ID.uuid())

    assert {:error, _} =
             NovelApplication.ProseCreationTool.prepare_snapshot(state, args, wrong_work)
  end

  test "chapter ordinals locate existing empty positions and explicit relative insertions without changing their identity" do
    x = fixture()
    target = %{"kind" => "chapter_seq", "chapter_seq" => 1, "chapter_title" => "既有空位"}
    assert {:ok, resolved} = NovelDomain.ProseCreation.resolve_chapter_target(x.state, target)
    assert resolved["slot_ref"] == wire(x.a)
    assert resolved["kind"] == "chapter_slot"

    goal = %{text: "填空位", source_ref: "author_input:fill", version: 1}
    opts = [returned: 1, goal: goal]
    assert {:ok, first} = single(x.state, target, opts)
    assert {:ok, %{next: state}} = StructureProposal.replay(x.state, first["structure"])
    target2 = %{target | "chapter_seq" => 2, "chapter_title" => "第二章"}
    assert {:ok, second} = single(state, target2, opts)
    assert {:ok, %{next: state}} = StructureProposal.replay(state, second["structure"])

    insertion = %{
      "kind" => "between_chapters",
      "after_chapter_seq" => 1,
      "before_chapter_seq" => 2,
      "chapter_title" => "插章"
    }

    assert {:ok, inserted} = single(state, insertion, opts)
    assert inserted["expected_chapter_seq"] == 2
    assert inserted["before_chapter_ref"] == "chapter:" <> second["chapter_id"]
    assert {:ok, %{next: inserted_state}} = StructureProposal.replay(state, inserted["structure"])
    assert :ok = NovelDomain.ProseCreation.verify_target(inserted_state, inserted)

    assert {:ok, %{volumes: [%{children: chapters}]}} =
             WorkStructure.slot_directory(inserted_state)

    assert Enum.map(chapters, & &1.object_ref) ==
             Enum.map([first, inserted, second], &{:chapter, &1["chapter_id"]})

    assert {:error, :chapter_position_changed} =
             single(
               state,
               %{"kind" => "after_chapter", "after_chapter_seq" => 1, "chapter_title" => "非显式插章"},
               opts
             )
  end

  test "正文工具只声明完整定位的章节位置，拒绝伪造的目标种类" do
    s = blank()
    {:ok, first} = single(s, open_book())
    {:ok, %{next: s}} = StructureProposal.replay(s, first["structure"])
    assert [] == NovelApplication.ProseInput.supply(request(s, nil, returned: 1), [])
    actual = request(s, nil)
    assert [spec] = NovelApplication.ProseInput.supply(actual, [])
    props = spec.input_schema["properties"]
    assert props["mode"]["enum"] == ["create"]

    assert Enum.uniq(Enum.map(props["target"]["anyOf"], & &1["properties"]["kind"]["enum"])) == [
             ["after_chapter"],
             ["after_volume"]
           ]

    assert Enum.any?(
             props["target"]["anyOf"],
             &Map.has_key?(&1["properties"], "after_chapter_seq")
           )

    args = %{
      "mode" => "create",
      "target" => open_book(),
      "body" => "又一开篇。",
      "used_materials" => [],
      "purpose" => "deliver",
      "request_confirmation" => false
    }

    assert {:error, :prose_target_required, _} =
             NovelApplication.ProseInput.delivery(args, %{actual | tools: [spec]})

    assert {:error, :prose_target_required, _} = NovelApplication.ProseInput.delivery(args, nil)
  end

  test "literal destinations name exact position rather than a generic creation kind" do
    alias NovelApplication.ProseInput
    state = blank()
    actual = request(state, nil)
    prose = ProseInput.supply(actual, [])

    assert [%{payload: %{"mode" => "create", "target" => %{"kind" => "opening"}}}] =
             ProseInput.literal_target_options(actual, prose, [], nil)

    {:ok, first} = single(state, open_book())
    {:ok, %{next: state}} = StructureProposal.replay(state, first["structure"])
    [volume] = state.volumes
    a = "chapter:" <> first["chapter_id"]

    {:ok, second} =
      single(state, %{
        "kind" => "after_chapter",
        "after_chapter_ref" => a,
        "chapter_title" => "第二章"
      })

    {:ok, %{next: pair}} = StructureProposal.replay(state, second["structure"])
    b = "chapter:" <> second["chapter_id"]
    actual = request(pair, nil)
    options = ProseInput.literal_target_options(actual, ProseInput.supply(actual, []), [], nil)

    assert MapSet.new(Enum.map(options, & &1.payload["target"])) ==
             MapSet.new([
               %{
                 "kind" => "between_chapters",
                 "after_chapter_ref" => a,
                 "before_chapter_ref" => b
               },
               %{"kind" => "after_chapter", "after_chapter_ref" => b},
               %{"kind" => "after_volume", "after_volume_ref" => "volume:" <> volume.id}
             ])

    partial = request(pair, nil, returned: 1)

    assert [] ==
             ProseInput.literal_target_options(partial, ProseInput.supply(partial, []), [], nil)

    stale = %{"stale" => true}

    assert [] ==
             ProseInput.literal_target_options(
               actual,
               ProseInput.supply(actual, [], true, [], stale),
               [],
               stale
             )
  end

  test "one opening uses only the actual blank structure, retains the prose and rejects a race" do
    state = blank()

    assert {:error, {:structure_read_required, _}} =
             single(state, open_book(), work_id: ID.uuid())

    assert {:error, {:structure_read_required, _}} = single(state, open_book(), returned: 0)
    assert {:ok, first} = single(state, open_book())
    assert first["body"] == "他把缆绳又绕了一圈。"
    assert first["chapter_title"] == "空票"
    assert first["scene_title"] == "船头"
    assert NovelDomain.ProseCreation.qualified_plan?(first)
    assert {:ok, other} = single(state, open_book())
    assert {:ok, accepted} = StructureProposal.replay(state, other["structure"])

    assert {:error, :structure_basis_stale} =
             StructureProposal.replay(accepted.next, first["structure"])

    assert {:error, :work_not_empty} = single(accepted.next, open_book())
    assert {:error, :work_not_empty} = single(fixture().state, open_book())

    assert {:ok, whole} = single(state, Map.delete(open_book(), "scene_title"))
    assert whole["scene_title"] == "空票"
    assert whole["body"] == first["body"]
    assert NovelDomain.ProseCreation.qualified_plan?(whole)

    assert {:error, {:invalid_prose_input, %{missing: ["target.scene_title"]}}} =
             single(state, Map.put(open_book(), "scene_title", ""))
  end

  test "continuation, explicit insertion and new volumes retain different boundaries" do
    s = blank()
    {:ok, first} = single(s, open_book())
    {:ok, %{next: s}} = StructureProposal.replay(s, first["structure"])
    [volume] = s.volumes
    a = "chapter:" <> first["chapter_id"]

    next = %{
      "kind" => "after_chapter",
      "after_chapter_ref" => a,
      "chapter_title" => "回声",
      "scene_title" => "脚步"
    }

    assert {:ok, second} = single(s, next)
    assert {:ok, %{next: pair}} = StructureProposal.replay(s, second["structure"])
    assert {:error, :chapter_position_changed} = single(pair, next)
    b = "chapter:" <> second["chapter_id"]

    insert =
      Map.merge(next, %{
        "kind" => "between_chapters",
        "before_chapter_ref" => b,
        "chapter_title" => "暗流"
      })

    assert {:ok, middle} = single(pair, insert)
    assert {:ok, %{next: triple}} = StructureProposal.replay(pair, middle["structure"])
    assert :ok = NovelDomain.ProseCreation.verify_target(triple, middle)
    assert {:ok, %{volumes: [%{children: chapters}]}} = WorkStructure.slot_directory(triple)
    assert Enum.map(chapters, & &1.title) == ["空票", "暗流", "回声"]
    assert {:error, :chapter_position_changed} = single(triple, insert)
    [_, _, right] = chapters
    right_gone = apply!(triple, [{:detach, right.slot_ref}])

    assert {:error, :prose_target_stale} =
             NovelDomain.ProseCreation.verify_target(right_gone, middle)

    new_volume =
      Map.merge(open_book(), %{
        "kind" => "after_volume",
        "after_volume_ref" => "volume:" <> volume.id,
        "volume_title" => "渡河"
      })

    assert {:ok, third} = single(pair, new_volume)
    assert {:ok, %{next: next_book}} = StructureProposal.replay(pair, third["structure"])

    assert {:ok, %{volumes: [_, %{title: "渡河", children: [%{chapter_seq: 3}]}]}} =
             WorkStructure.slot_directory(next_book)

    assert {:error, :volume_position_changed} = single(next_book, new_volume)

    assert {:error, :chapter_position_changed} =
             single(
               next_book,
               %{
                 insert
                 | "after_chapter_ref" => b,
                   "before_chapter_ref" => "chapter:" <> third["chapter_id"]
               }
             )
  end

  test "a formal empty slot cannot be guessed, filled twice or silently appended" do
    x = fixture()

    target = %{
      "kind" => "chapter_slot",
      "slot_ref" => wire(x.a),
      "chapter_title" => "渡口",
      "scene_title" => "小屋"
    }

    assert {:ok, first} = single(x.state, target)
    assert {:ok, %{next: next}} = StructureProposal.replay(x.state, first["structure"])
    assert {:error, :chapter_slot_unavailable} = single(next, target)

    assert {:error, :chapter_slot_unavailable} =
             single(next, %{target | "slot_ref" => wire(x.volume)})

    assert {:ok, %{volumes: [%{children: [%{title: "渡口"}, %{chapter_seq: 2, object_ref: nil}]}]}} =
             WorkStructure.slot_directory(next)

    assert {:error, :chapter_not_empty} =
             single(
               next,
               %{
                 "kind" => "empty_chapter",
                 "chapter_ref" => "chapter:" <> first["chapter_id"],
                 "scene_title" => "替换",
                 "base_hash" => "old"
               }
             )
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
      "pending" => true,
      "outcome" => nil,
      "source_session_id" => "session",
      "source_turn_ref" => "turn",
      "source_tool_result_ref" => "reserve-call",
      "payload" => parent.payload
    }

    source = request(state, nil)

    run =
      Map.merge(source.run, %{
        session_id: "session",
        parent_turn_ref: "turn"
      })

    receipt =
      RequestIR.Observation.block("reserve-call", %{
        status: "ok",
        source_refs: [%{ref: "artifact:reservation"}],
        content: %{
          "material_kind" => "proposal_receipt",
          "artifact_type" => "structure",
          "artifact_id" => "reservation",
          "status" => "delivered",
          "reserved_chapters" =>
            NovelApplication.ProseCreationTool.reserved_chapters(parent.payload)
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
              NovelApplication.StructureTool.spec().schema_version
            )
          ]),
          RequestIR.message(:tool, :tool_result, [receipt])
        ]

    source = %{
      source
      | run: run,
        messages: NovelCommon.RequestIR.MessageCoverage.annotate(messages, run)
    }

    assert {:ok, supplied} = RequestIR.Transcript.select_supply(source)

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
        assert {:ok, "artifact:reservation"} =
                 NovelApplication.ProseCreationTool.reservation_for(supplied, change["slot_ref"])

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
               Map.put(entry, "pending", false),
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
             schema_version: "read_archive/v18",
             input_schema: %{"properties" => %{"facet" => %{"enum" => facets}}}
           } =
             Enum.find(AgentTools.specs(), &(&1.name == "read_archive"))

    assert "structure" in facets and "chapters" in facets and "later" not in facets and
             "decisions" not in facets

    assert %{
             artifact: nil,
             observation: %{status: "unavailable", content: %{"error_code" => "unknown_tool"}}
           } =
             AgentTools.execute(
               "propose_structure",
               Map.put(fill(x.a, "候选"), "request_confirmation", false),
               "call-new",
               context
             )

    assert %{
             artifact: nil,
             observation: %{status: "unavailable", content: %{"error_code" => "unknown_tool"}}
           } =
             AgentTools.execute("read_archive", %{"facet" => "structure"}, "call-read", context)

    assert %{
             artifact: nil,
             observation: %{
               status: "unavailable",
               content: %{"error_code" => "author_source_required"}
             }
           } =
             AgentTools.execute(
               "propose_verbatim_content",
               %{
                 "request_ref" => "R-madeup",
                 "target" => "T-structure",
                 "source_fields" => %{"structure" => %{"quote" => "候选"}}
               },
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

    basis = [
      %{
        "kind" => "chapter",
        "ref" => "chapter:prior",
        "version" => "prior-v",
        "observation_refs" => ["observation:prior"],
        "source_session_id" => "session"
      }
    ]

    design = %{
      "ref" => "observation:working-design",
      "version" => "design-v",
      "design" => %{"chapter_role" => "归人进镇"},
      "material_basis" => basis
    }

    assert {:ok, payload} =
             ProseCandidate.build(
               plan |> Map.put("observation_refs", []) |> Map.put("working_design", design),
               basis
             )

    entry = %{
      "artifact_id" => "pending",
      "artifact_type" => "prose_fragment",
      "pending" => true,
      "outcome" => nil,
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
        parent_turn_ref: "turn"
      })

    messages =
      source.messages ++
        [
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(
              "read_delivery",
              %{"candidate_ref" => "artifact:pending"},
              "candidate-read",
              "read_delivery/v2"
            )
          ]),
          RequestIR.message(:tool, :tool_result, [
            RequestIR.Observation.block("candidate-read", observation)
          ])
        ]

    source = %{source | run: run, messages: MessageCoverage.annotate(messages, run)}
    assert {:ok, supplied} = RequestIR.Transcript.select_supply(source)
    assert {:ok, revised} = ProseTool.prepare_candidate_revision(input, entry, supplied, [])
    assert revised["body"] == "前文。\r\n次日归来。\r\n结尾。"
    assert revised["revision_of"]["artifact_ref"] == "artifact:pending"
    assert revised["revision_of"]["observation_refs"] == ["observation:candidate-read"]
    assert Map.drop(revised, ["body", "revision_of"]) == Map.delete(payload, "body")
    assert x.state.chapters == [] and x.state.scenes == []

    # The exact same pending original can be retitled without changing a single body byte,
    # the actual structure placement, source material or working design.
    assert observation.content["editable_chapter_title"] == "归来"

    title_input = %{
      "mode" => "retitle_candidate",
      "candidate_ref" => "artifact:pending",
      "candidate_base_hash" => observation.content["base_hash"],
      "chapter_title" => "留给她拆",
      "used_materials" => []
    }

    assert [title_spec] = NovelApplication.ProseInput.supply(supplied, [])
    assert "retitle_candidate" in title_spec.input_schema["properties"]["mode"]["enum"]

    assert :ok =
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{
                 name: "propose_prose",
                 arguments:
                   Map.merge(title_input, %{
                     "purpose" => "deliver",
                     "request_confirmation" => false
                   })
               },
               [title_spec]
             )

    assert {:ok, retitled} =
             ProseTool.prepare_candidate_revision(title_input, entry, supplied, [])

    assert retitled["chapter_title"] == "留给她拆"
    assert retitled["body"] == original
    assert retitled["chapter_id"] == payload["chapter_id"]
    assert retitled["target_path"] == payload["target_path"]
    assert retitled["material_basis"] == basis
    assert retitled["working_design"] == design
    assert retitled["revision_of"]["artifact_ref"] == "artifact:pending"
    assert retitled["revision_of"]["observation_refs"] == ["observation:candidate-read"]
    assert payload["chapter_title"] == "归来"

    revised_entry =
      Map.merge(entry, %{
        "artifact_id" => "retitled",
        "source_turn_ref" => "new-turn",
        "source_tool_result_ref" => "retitle-call",
        "source_delivered_at" => "2026-12-24T00:01:00Z",
        "title" => "留给她拆",
        "payload" => retitled
      })

    old_entry = Map.put(entry, "source_delivered_at", "2026-12-24T00:00:00Z")
    versions = Enum.map([old_entry, revised_entry], &NovelDomain.CandidateVersion.from_entry/1)
    lineage = NovelDomain.CandidateLineage.build(versions)

    assert NovelDomain.CandidateLineage.draft_origin(lineage, "artifact:retitled") ==
             "artifact:pending"

    assert [first, second] =
             NovelDomain.CandidateLineage.number_drafts([old_entry, revised_entry], lineage)

    assert first["draft_number"] == 1
    assert second["draft_number"] == 2
    assert second["draft_origin"] == "artifact:pending"

    forged = put_in(revised_entry, ["payload", "working_design"], %{"ref" => "unrelated"})

    rejected =
      NovelDomain.CandidateLineage.build(
        Enum.map([old_entry, forged], &NovelDomain.CandidateVersion.from_entry/1)
      )

    assert NovelDomain.CandidateLineage.draft_origin(rejected, "artifact:retitled") ==
             "artifact:retitled"

    assert {:error, :candidate_revision_no_change} =
             ProseTool.prepare_candidate_revision(
               Map.put(title_input, "chapter_title", "归来"),
               entry,
               supplied,
               []
             )

    assert {:error, :stale_candidate_base} =
             ProseTool.prepare_candidate_revision(
               Map.put(title_input, "candidate_base_hash", "stale"),
               entry,
               supplied,
               []
             )

    assert {:error, :candidate_revision_unavailable} =
             ProseTool.prepare_candidate_revision(
               title_input,
               Map.put(entry, "pending", false),
               supplied,
               []
             )

    assert {:ok, materialized} = StructureProposal.replay(x.state, retitled["structure"])
    assert :ok = ProseCreation.verify_target(materialized.next, retitled)
    assert Enum.any?(materialized.next.chapters, &(&1.title == "留给她拆"))
    assert not Enum.any?(materialized.next.chapters, &(&1.title == "归来"))

    # The unchanged original cannot be committed independently after the retitled alternative.
    assert {:error, _} = StructureProposal.replay(materialized.next, payload["structure"])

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

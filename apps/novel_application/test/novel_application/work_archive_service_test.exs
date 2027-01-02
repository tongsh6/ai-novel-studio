defmodule NovelApplication.WorkArchiveServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.{AgentTools, WorkArchiveService, WorkService}
  alias NovelFoundation.Enums.{AdoptionStatus, StructureStatus}
  alias NovelPersistence.{Repo, WorkStructureRepo}
  alias NovelPersistence.Schemas.Draft
  import NovelPersistence.DataCase, only: [adopt_fixture: 2]

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(pid) end)
    {:ok, work} = WorkService.create(%{title: "档案测试", genre: "悬疑"})
    %{work: work}
  end

  test "读目录和绑定已有章位使用互斥参数，误传时明确告知如何重读", %{work: work} do
    tools = AgentTools.specs()
    archive = Enum.find(tools, &(&1.name == "read_archive"))
    [ordinary, binding, new_position] = archive.input_schema["oneOf"]
    refute Map.has_key?(ordinary["properties"], "for_operation")
    assert binding["properties"]["facet"]["enum"] == ["chapters"]
    assert binding["required"] == ~w(facet target_ref for_operation)
    assert new_position["required"] == ~w(facet for_operation chapter_target)
    refute Map.has_key?(new_position["properties"], "target_ref")

    context = %{
      work_id: work.id,
      actual_request: %NovelCommon.RequestIR{run: %{work_id: work.id}, tools: tools}
    }

    for args <- [
          %{"facet" => "structure", "for_operation" => "propose_prose"},
          %{"facet" => "chapters", "for_operation" => "propose_prose"},
          %{"facet" => "chapters", "target_ref" => "chapter:wrong", "expected_chapter_seq" => 2}
        ] do
      result = AgentTools.execute("read_archive", args, "wrong-position", context)
      assert result.observation.content["error_code"] == "invalid_archive_position"
      assert result.observation.content["summary"] =~ "chapters"
      assert result.observation.content["summary"] =~ "chapter_target"
      refute Map.has_key?(result.observation.content, "creation_target")
    end

    result =
      AgentTools.execute("read_archive", %{"facet" => "structure"}, "read-directory", context)

    assert result.observation.status == "ok"
    assert result.observation.content["facts"] != []
    refute Map.has_key?(result.observation.content, "creation_target")
  end

  test "the same sentence can be proposed and filed for different purposes", %{work: work} do
    text = "城里的钟倒着走。"
    context = %{work_id: work.id, turn_id: "turn"}

    for {tool, category, type, facet} <- [
          {"propose_new_world_rule", "world_rule", "WORLD_RULE", "rules"},
          {"propose_world_setting", "foreshadowing", "FORESHADOWING", "foreshadowing"},
          {"propose_world_setting", "plot_fact", "PLOT_FACT", "foreshadowing"},
          {"propose_style_rule", "style_rule", "STYLE_RULE", "rules"},
          {"propose_writing_constraint", "constraint", "CONSTRAINT", "rules"}
        ] do
      args =
        if tool in ["propose_new_world_rule", "propose_style_rule", "propose_writing_constraint"],
          do: %{"content" => text, "used_materials" => []},
          else: %{"content" => text, "category" => category, "used_materials" => []}

      proposal =
        AgentTools.execute(
          tool,
          Map.put(args, "request_confirmation", false),
          "new",
          context
        )

      assert %{"artifact_type" => kind, "payload" => payload} = proposal.artifact
      assert payload["category"] == category

      assert {:ok, %{"type" => ^type, "memory_id" => id}} =
               adopt_fixture(work.id, %{artifact_type: kind, payload: payload})

      assert {:ok, %{facts: facts}} = WorkArchiveService.read(work.id, facet)
      ref = "memory:" <> id

      assert Enum.any?(
               facts,
               &match?(%{"ref" => ^ref, "data" => %{"type" => ^type, "content" => ^text}}, &1)
             )
    end
  end

  test "reads all archive facets with pagination and strict work_id isolation", %{work: work} do
    {:ok, other} = WorkService.create(%{title: "无关作品"})

    {:ok, _} =
      adopt_fixture(other.id, %{
        artifact_type: "world_setting",
        payload: %{
          "title" => "外部秘密",
          "content" => "不应跨作品可见",
          "category" => "foreshadowing",
          "material_basis" => []
        }
      })

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "character_seed",
        payload: %{
          "mode" => "create",
          "material_basis" => [],
          "name" => "周明",
          "role" => "法医",
          "summary" => "敏锐冷静",
          "narrative_role" => "SUPPORTING"
        }
      })

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "world_setting",
        payload: %{
          "title" => "雨夜线索",
          "content" => "凶器是一把旧怀表",
          "category" => "foreshadowing",
          "material_basis" => []
        }
      })

    {:ok, _} =
      adopt_fixture(work.id, %{
        artifact_type: "world_setting",
        payload: %{
          "title" => "叙事约束",
          "content" => "保持冷峻克制",
          "category" => "style_rule",
          "material_basis" => []
        }
      })

    volume = attach(work.id, :volume, {:work, work.id}, "卷")

    for seq <- [1, 2] do
      chapter = attach(work.id, :chapter, {:volume, volume}, "渡口")
      scene = attach(work.id, :scene, {:chapter, chapter}, "读信")

      %Draft{}
      |> Draft.changeset(%{
        work_id: work.id,
        scene_id: scene,
        document: NovelDomain.ProseDocument.from_text("沈砚读信。第#{seq}段保留 [id=作者原文]。"),
        status: AdoptionStatus.accepted(),
        revision: 1
      })
      |> Repo.insert!()
    end

    assert {:ok, chapter_page} = WorkArchiveService.read(work.id, "chapters")

    assert [
             %{"ref" => "volume:" <> _ = volume_ref, "data" => %{"volume_seq" => 1}},
             %{
               "ref" => first,
               "data" => %{
                 "title" => "渡口",
                 "chapter_seq" => 1,
                 "volume_ref" => first_parent,
                 "position_label" => "第1章"
               }
             },
             %{
               "ref" => second,
               "data" => %{
                 "title" => "渡口",
                 "chapter_seq" => 2,
                 "volume_ref" => second_parent,
                 "position_label" => "第2章"
               }
             }
           ] = chapter_page.facts

    assert first_parent == volume_ref
    assert second_parent == volume_ref
    refute first == second
    refute Map.has_key?(chapter_page, :text)
    refute Jason.encode!(chapter_page.facts) =~ "[id=作者原文]"

    for facet <- WorkArchiveService.facets() do
      assert {:ok, page} = WorkArchiveService.read(work.id, facet)
      assert {:ok, version} = WorkArchiveService.source_version(work.id, facet)
      assert page.source_version == version
      refute Map.has_key?(page, :text)
      assert Enum.all?(page.facts, &is_map(&1["data"]))
      assert page.refs == Enum.map(page.facts, &Map.take(&1, ["ref", "material_version"]))

      if facet in ["pending", "decisions", "later"],
        do: assert(page.facts == []),
        else: assert(page.facts != [])
    end

    context = %{
      work_id: work.id,
      turn_id: "read-test",
      actual_request: %NovelCommon.RequestIR{
        run: %{work_id: work.id, session_id: "read-test"},
        supply: %{},
        tools: AgentTools.specs()
      }
    }

    search =
      NovelApplication.AgentTools.execute("search_prose", %{"query" => "读信"}, "search", context).observation

    assert Enum.sort(Enum.map(search.source_refs, & &1.chapter_seq)) == [1, 2]
    assert MapSet.new(Enum.map(search.source_refs, & &1.ref)) == MapSet.new([first, second])
    assert Enum.all?(search.content["hits"], &String.contains?(&1["snippet"], "读信"))

    assert length(search.content["hits"]) == 2

    Enum.each(search.content["hits"], fn hit ->
      assert %{"ref" => "chapter:" <> id, "chapter_source" => source} = hit
      assert source == %{"tool" => "read_chapter", "arguments" => %{"chapter_id" => id}}

      read =
        AgentTools.execute(source["tool"], source["arguments"], "read-actual", context).observation

      assert read.status == "ok"
      assert read.content["chapter_id"] == id
    end)

    # 新契约由实际检索回执生成续读，不再让模型填写偏移。
    alias NovelCommon.RequestIR

    first_page =
      AgentTools.execute("search_prose", %{"query" => "读信", "limit" => 1}, "search-page", context).observation

    assert first_page.status == "partial"
    cursor = first_page.content["next_cursor"]
    assert is_binary(cursor)

    next_request = %{
      context.actual_request
      | messages: [
          RequestIR.message(:tool, :tool_result, [
            RequestIR.Observation.block(first_page.call_id, first_page)
          ])
        ]
    }

    next_context = %{context | actual_request: next_request}

    next_page =
      AgentTools.execute("search_prose", %{"cursor" => cursor}, "search-next", next_context).observation

    assert next_page.status == "ok"

    assert MapSet.new(first_page.source_refs ++ next_page.source_refs, & &1.ref) ==
             MapSet.new([first, second])

    refute Map.has_key?(next_page.content, "next_cursor")
    scoped_args = %{"query" => "读信", "limit" => 1, "from_chapter_seq" => 1, "to_chapter_seq" => 2}
    scoped = AgentTools.execute("search_prose", scoped_args, "scoped-search", context).observation
    assert scoped.status == "partial"
    assert scoped.content["selector"] == scoped_args
    # Scope/version and query ordering are independent. Even an unchanged source
    # cannot reuse a cursor when the FTS result order has changed.
    changed_order = put_in(scoped, [:coverage, "order_version"], "other-order")

    assert NovelApplication.MaterialPage.continuation_version(scoped) !=
             NovelApplication.MaterialPage.continuation_version(changed_order)

    scoped_request = %{
      context.actual_request
      | messages: [
          RequestIR.message(:tool, :tool_result, [
            RequestIR.Observation.block(scoped.call_id, scoped)
          ])
        ]
    }

    scoped_next =
      AgentTools.execute(
        "search_prose",
        %{"cursor" => scoped.content["next_cursor"]},
        "scoped-next",
        %{context | actual_request: scoped_request}
      ).observation

    assert scoped_next.status == "ok"
    assert scoped_next.content["selector"] == scoped_args

    assert MapSet.new(scoped.source_refs ++ scoped_next.source_refs, & &1.ref) ==
             MapSet.new([first, second])

    bad_scope =
      AgentTools.execute(
        "search_prose",
        Map.put(scoped_args, "volume_ref", "volume:" <> volume),
        "mixed-scope",
        context
      ).observation

    refute bad_scope.status in ["ok", "partial"]

    assert AgentTools.execute("read_chapter", %{"cursor" => cursor}, "wrong-read", next_context).observation.content[
             "error_code"
           ] == "invalid_read_cursor"

    assert AgentTools.execute("search_prose", %{"cursor" => cursor}, "hidden-read", context).observation.content[
             "error_code"
           ] == "invalid_read_cursor"

    assert AgentTools.execute(
             "search_prose",
             %{"query" => "读信", "offset" => 1},
             "raw-offset",
             context
           ).observation.content["error_code"] == "invalid_read_cursor"

    directory =
      AgentTools.execute("read_archive", %{"facet" => "chapters"}, "directory", context).observation

    assert directory.status == "ok", inspect(directory.content)

    assert Enum.all?(directory.content["facts"], fn
             %{"data" => %{"object_ref" => "chapter:" <> id}} = fact ->
               fact["chapter_source"] == %{
                 "tool" => "read_chapter",
                 "arguments" => %{"chapter_id" => id}
               }

             fact ->
               not Map.has_key?(fact, "chapter_source")
           end)

    assert Enum.count(directory.content["facts"], &Map.has_key?(&1, "chapter_source")) == 2

    missing =
      AgentTools.execute(
        "read_chapter",
        %{"chapter_id" => "not-a-chapter"},
        "bad-chapter",
        context
      ).observation

    assert missing.status == "unavailable"
    assert missing.content["summary"] =~ "chapter_seq"
    assert missing.content["summary"] =~ "chapter_source.arguments"

    assert {:ok, %{facts: [%{"ref" => "archive:profile", "data" => profile}]}} =
             WorkArchiveService.read(work.id, "profile")

    assert profile["title"] == "档案测试"

    [row] = WorkArchiveService.characters(work.id)

    %{"ref" => ref, "data" => character} =
      NovelApplication.CharacterRead.profile_fact(row, nil, true)

    assert {:error, {:unknown_facet, "characters", _}} =
             WorkArchiveService.read(work.id, "characters")

    assert character["name"] == "周明"
    assert character["narrative_role"] == "SUPPORTING"

    # A real character reference identifies a revision target, not an archive selector.
    args = %{"facet" => "characters", "target_ref" => ref}
    rejected = AgentTools.execute("read_archive", args, "targeted", %{work_id: work.id})
    assert rejected.artifact == nil
    assert rejected.observation.status == "unavailable"
    assert rejected.observation.source_refs == []
    assert rejected.observation.content["error_code"] == "invalid_archive_target"
    refute rejected.observation.content["summary"] =~ "outline"

    rejected_list =
      AgentTools.execute("read_archive", %{"facet" => "characters"}, "page", %{work_id: work.id})

    assert rejected_list.observation.status == "unavailable"

    tools = AgentTools.specs()
    archive = Enum.find(tools, &(&1.name == "read_archive"))
    refute "characters" in archive.input_schema["properties"]["facet"]["enum"]
    refute "character_passages" in archive.input_schema["properties"]["facet"]["enum"]
    experiences = Enum.find(tools, &(&1.name == "read_character_experiences"))
    assert Enum.sort(Map.keys(experiences.input_schema["properties"])) == ~w(chapter_ref query)
    assert Enum.any?(tools, &(&1.name == "correct_character_passage_summary"))

    assert AgentTools.execute("read_archive", %{"facet" => "character_passages"}, "retired", %{
             work_id: work.id
           }).observation.status == "unavailable"

    assert Enum.any?(tools, &(&1.name == "find_characters"))
    assert Enum.any?(tools, &(&1.name == "read_character_profile"))

    assert {:ok, %{facts: [%{"data" => foreshadowing}]}} =
             WorkArchiveService.read(work.id, "foreshadowing")

    assert foreshadowing["type"] == "FORESHADOWING"
    assert Jason.encode!(foreshadowing) =~ "旧怀表"
    refute Jason.encode!(foreshadowing) =~ "不应跨作品可见"

    assert {:ok, %{facts: [%{"data" => rule}]}} = WorkArchiveService.read(work.id, "rules")
    assert rule["type"] == "STYLE_RULE"
    assert rule["content"] =~ "冷峻克制"

    assert {:ok, %{facts: [%{"ref" => "archive:stats", "data" => stats} = stat]}} =
             WorkArchiveService.read(work.id, "stats")

    assert stats["characters"] == 1
    refute Map.has_key?(stat, "material_version")

    assert {:error, {:unknown_facet, "ledgers", _}} = WorkArchiveService.read(work.id, "ledgers")

    for n <- 1..9 do
      assert {:ok, _} =
               adopt_fixture(work.id, %{
                 artifact_type: "world_setting",
                 payload: %{
                   "category" => "style_rule",
                   "title" => "规则#{n}",
                   "content" => String.duplicate("潮水", 600),
                   "material_basis" => []
                 }
               })
    end

    archive_page =
      AgentTools.execute("read_writing_rules", %{}, "rules-page", context).observation

    assert archive_page.status == "partial"
    archive_cursor = archive_page.content["next_cursor"]
    assert is_binary(archive_cursor)

    archive_request = %{
      context.actual_request
      | messages: [
          RequestIR.message(:tool, :tool_result, [
            RequestIR.Observation.block(archive_page.call_id, archive_page)
          ])
        ]
    }

    archive_next =
      AgentTools.execute("read_writing_rules", %{"cursor" => archive_cursor}, "rules-next", %{
        context
        | actual_request: archive_request
      }).observation

    assert archive_next.coverage["offset"] == archive_page.next_offset
    assert archive_next.status in ["ok", "partial"]

    # 正文来源发生实际写入后，不能把旧命中游标拼进新索引。
    new_chapter = attach(work.id, :chapter, {:volume, volume}, "新章")
    new_scene = attach(work.id, :scene, {:chapter, new_chapter}, "读信")

    %Draft{}
    |> Draft.changeset(%{
      work_id: work.id,
      scene_id: new_scene,
      document: NovelDomain.ProseDocument.from_text("他读信。"),
      status: AdoptionStatus.accepted(),
      revision: 1
    })
    |> Repo.insert!()

    stale_search =
      AgentTools.execute("search_prose", %{"cursor" => cursor}, "changed-search", next_context).observation

    assert stale_search.content["error_code"] == "read_source_changed"
  end

  defp attach(work_id, kind, owner, title) do
    slot = {:slot, kind, Ecto.UUID.generate()}
    id = Ecto.UUID.generate()
    object = %{id: id, work_id: work_id, title: title, status: StructureStatus.planned()}

    assert {:ok, {:ok, _}} =
             Repo.transaction(fn ->
               WorkStructureRepo.apply_slots(
                 work_id,
                 [
                   {:reserve, slot, owner, :last},
                   {:create_attach, slot, object}
                 ],
                 []
               )
             end)

    id
  end
end

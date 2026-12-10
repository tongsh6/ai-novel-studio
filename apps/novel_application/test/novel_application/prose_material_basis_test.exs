defmodule NovelApplication.ProseMaterialBasisTest do
  use ExUnit.Case, async: true

  alias NovelApplication.{AgentTools, ProseMaterialBasis, WorkArchiveService}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelDomain.Outline
  alias NovelPersistence.CreativeMaterialRepo

  @run %{
    work_id: "work",
    workspace_id: "work",
    session_id: "session",
    run_id: "run",
    parent_turn_ref: "turn"
  }

  defp request(reads, tail \\ []) do
    messages =
      [
        RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
        RequestIR.message(:user, :author, [RequestIR.text_block("续写渡口")], %{
          source_refs: [%{ref: "author_input:turn"}]
        })
      ] ++
        Enum.flat_map(reads, fn {name, args, schema, observation} ->
          call = observation.call_id

          [
            RequestIR.message(:assistant, :model, [
              RequestIR.tool_call_block(name, args, call, schema)
            ]),
            RequestIR.message(:tool, :tool_result, [
              RequestIR.observation_block(call, observation)
            ])
          ]
        end) ++ tail

    source =
      RequestIR.new(%{
        context_scope: :session,
        run: @run,
        system: RequestIR.system_envelope(run_role: "authoring_agent", instructions: "创作"),
        messages: MessageCoverage.annotate(messages, @run),
        tools: AgentTools.specs()
      })

    assert {:ok, selected} = RequestIR.select_supply(source)
    {source, selected}
  end

  defp selection(call, ref),
    do: %{"observation_ref" => "observation:" <> call, "source_ref" => ref}

  defp hit(id, title, body, seq) do
    %{
      chapter_id: id,
      chapter_title: title,
      chapter_seq: seq,
      source_hash: :crypto.hash(:sha256, body) |> Base.encode16(case: :lower),
      literal_match_count: 1,
      snippet: body
    }
  end

  test "a real search observation binds only selected hits and not all material supplied" do
    a = hit("a", "渡口", "雨打船篷。", 1)
    b = hit("b", "客栈", "雨落旧灯。", 2)

    observation =
      AgentTools.search_observation("雨", "search", %{
        hits: [a, b],
        more_chapters: true,
        source_version: "actual-search-version"
      })

    read = {"search_prose", %{"query" => "雨"}, "tools/v1", observation}
    {unsupplied, selected} = request([read])

    assert {:ok, [basis]} =
             ProseMaterialBasis.bind("work", selected, [selection("search", "chapter:a")])

    assert basis["kind"] == "search_excerpt"
    assert basis["ref"] == "chapter:a"
    assert basis["observation_refs"] == ["observation:search"]
    assert basis["version"] == CreativeMaterialRepo.version("search_excerpt", a)

    refute basis["version"] == CreativeMaterialRepo.version("search_excerpt", b)
    assert {:ok, []} = ProseMaterialBasis.bind("work", selected, [])

    assert {:error, :creative_material_required} =
             ProseMaterialBasis.bind("work", unsupplied, [selection("search", "chapter:a")])

    assert {:error, :creative_material_required} =
             ProseMaterialBasis.bind("other", selected, [selection("search", "chapter:a")])

    assert {:error,
            {:creative_material_required,
             [{0, :source_ref_unavailable}, {1, :observation_unavailable}]}} =
             ProseMaterialBasis.bind("work", selected, [
               selection("search", "chapter:unknown"),
               selection("guessed", "chapter:a")
             ])

    revoked =
      RequestIR.message(:scope_update, :application, [
        %{
          type: "scope",
          content: %{
            "work_id" => "work",
            "coverage" => %{"observation:search" => %{"status" => "stale"}}
          }
        }
      ])

    {_, stale} = request([read], [revoked])

    assert {:error, {:creative_material_required, [{0, :observation_unavailable}]}} =
             ProseMaterialBasis.bind("work", stale, [selection("search", "chapter:a")])
  end

  test "a long targeted design is qualified by actual continuous pages, not a directory or a partial page" do
    snapshot = %{
      work_id: "work",
      main_outline: %{"synopsis" => String.duplicate("甲", 6005), "source_ref" => "artifact:a"},
      volumes: [],
      chapters: [],
      scenes: [],
      slots: []
    }

    ref = Outline.main_ref(snapshot)
    args = %{"facet" => "outline", "target_ref" => ref}

    page_read = fn page, call, request_args ->
      page =
        Map.merge(page, %{
          facet: "outline",
          target_ref: request_args["target_ref"],
          work_id: "work"
        })

      assert {:ok, obs} = AgentTools.archive_observation(page, request_args, nil, call)
      {"read_archive", request_args, "read_archive/v4", obs}
    end

    assert {:ok, first} = WorkArchiveService.outline_page(snapshot, ref, 0)
    assert {:ok, last} = WorkArchiveService.outline_page(snapshot, ref, first.next_offset)
    assert {:ok, directory} = WorkArchiveService.outline_page(snapshot, nil, 0)

    r1 = page_read.(first, "first", args)
    r2 = page_read.(last, "last", Map.put(args, "offset", first.next_offset))
    rd = page_read.(directory, "directory", %{"facet" => "outline"})

    {_, partial} = request([r1])

    assert {:error, {:creative_material_required, [{0, :outline_incomplete}]}} =
             ProseMaterialBasis.bind("work", partial, [selection("first", ref)])

    rejected =
      AgentTools.execute(
        "propose_prose",
        %{
          "mode" => "create",
          "chapter_ref" => "chapter:actual",
          "scene_ref" => "local:scene",
          "body" => "新正文。",
          "used_materials" => [
            selection("first", ref),
            selection("not-supplied", ref)
          ]
        },
        "rejected-material",
        %{work_id: "work", actual_request: partial}
      )

    assert rejected.artifact == nil
    assert rejected.observation.retryable == false
    assert rejected.observation.content["error_code"] == "creative_material_required"
    assert rejected.observation.content["summary"] =~ "used_materials[0]：定点大纲尚未完整读取"
    assert rejected.observation.content["summary"] =~ "used_materials[1]：observation_ref 未在本次实际供应"

    {_, complete} = request([r1, r2, rd])
    assert {:ok, [basis]} = ProseMaterialBasis.bind("work", complete, [selection("last", ref)])
    assert basis["version"] == first.source_version
    assert basis["kind"] == "outline"
    assert basis["observation_refs"] == ["observation:first", "observation:last"]

    assert {:error, {:creative_material_required, [{0, :outline_target_required}]}} =
             ProseMaterialBasis.bind("work", complete, [selection("directory", ref)])
  end

  test "literary versions distinguish actual content from passive numbering and unrelated facts" do
    chapter = %{
      id: "chapter",
      title: "渡口",
      base_hash: "real-body-and-draft-version",
      summary: "抵达渡口",
      chapter_summary: "雨夜登船",
      reachable: true,
      seq: 3,
      position_label: "第3章"
    }

    original = CreativeMaterialRepo.version("chapter", chapter)

    assert CreativeMaterialRepo.version("chapter", %{chapter | seq: 8, position_label: "第8章"}) ==
             original

    for {key, value} <- [
          base_hash: "revised-body",
          chapter_summary: "改为白昼",
          summary: "留在客栈",
          reachable: false
        ] do
      refute CreativeMaterialRepo.version("chapter", Map.put(chapter, key, value)) == original
    end

    rule = %{
      id: "rule",
      type: "constraint",
      scope: "WORK",
      summary: "夜禁",
      content: "夜间禁航",
      version: 1
    }

    refute CreativeMaterialRepo.version("memory", %{rule | content: "允许夜航", version: 2}) ==
             CreativeMaterialRepo.version("memory", rule)

    assert CreativeMaterialRepo.version("memory", Map.put(rule, :unrelated, "other fact")) ==
             CreativeMaterialRepo.version("memory", rule)
  end

  test "native prose proposal requires an explicit material selection before any storage work" do
    result =
      AgentTools.execute("propose_prose", %{"mode" => "create"}, "missing-material", %{
        work_id: "work"
      })

    assert result.artifact == nil
    assert result.observation.status == "unavailable"
    assert result.observation.content["summary"] =~ "used_materials"
    assert result.observation.content["error_code"] == "invalid_prose_input"
    assert result.observation.retryable == false
  end

  test "actual first-prose field rejection identifies all offending fields and participates in the existing no-progress proof" do
    alias NovelApplication.ProseTool

    args = %{
      "mode" => "create",
      "chapter_ref" => "chapter:actual",
      "chapter_id" => "actual",
      "chapter_seq" => "7",
      "body" => "新正文。",
      "used_materials" => []
    }

    reject = fn call, input ->
      result = AgentTools.execute("propose_prose", input, call, %{work_id: "work"})
      assert result.artifact == nil
      assert result.observation.status == "unavailable"
      assert result.observation.retryable == false
      assert result.observation.content["error_code"] == "invalid_prose_input"

      {RequestIR.tool_call_block("propose_prose", input, call, ProseTool.spec().schema_version),
       RequestIR.observation_block(call, result.observation)}
    end

    {_, first} = reject.("first-rejection", args)
    assert first.content["summary"] =~ "scene_ref"
    assert first.content["summary"] =~ "chapter_id, chapter_seq"
    refute first.content["summary"] =~ "已有正文"

    {_, actual} = request([{"propose_prose", args, ProseTool.spec().schema_version, first}])
    {second_call, second} = reject.("second-rejection", args)
    assert {[marked], nil} = AgentTools.repeat_feedback(actual, [second_call], [second])
    assert marked.content["progress_feedback"]["kind"] == "unchanged_rejection"

    {_, repeated} =
      request([
        {"propose_prose", args, ProseTool.spec().schema_version, first},
        {"propose_prose", args, ProseTool.spec().schema_version, marked}
      ])

    {third_call, third} = reject.("third-rejection", args)

    assert {[_], [%{"kind" => "unchanged_rejection"}]} =
             AgentTools.repeat_feedback(repeated, [third_call], [third])

    changed = Map.delete(args, "chapter_id")
    {changed_call, changed_obs} = reject.("changed-rejection", changed)

    assert {[^changed_obs], nil} =
             AgentTools.repeat_feedback(repeated, [changed_call], [changed_obs])
  end

  test "all revisions bind actual source coverage and share one executable candidate version" do
    alias NovelApplication.ProseTool
    alias NovelCommon.RequestIR.Observation
    alias NovelDomain.{ProseCandidate, ProseRevision}

    text = String.duplicate("甲", 6_005) <> "\n末句。"

    chapter = %{
      id: "chapter",
      work_id: @run.work_id,
      title: "渡口",
      seq: 3,
      base_hash: "actual-chapter-base",
      summary: nil,
      chapter_summary: nil,
      content: text,
      scenes: [%{id: "scene", seq: 1, draft_id: "draft", revision: 1, content: text}]
    }

    read = fn offset, call ->
      assert {:ok, page} = ProseRevision.page(chapter, offset)
      args = %{"chapter_id" => chapter.id, "offset" => offset}

      observation = %{
        call_id: call,
        status: if(page.offset == 0 and is_nil(page.next_offset), do: "ok", else: "partial"),
        source_refs: [%{ref: "chapter:" <> chapter.id, label: chapter.title}],
        versions: Observation.version_binding(call, AgentTools.chapter_material_version(chapter)),
        coverage: %{
          "kind" => "character_range",
          "offset" => offset,
          "returned" => (page.next_offset || page.total_chars) - offset,
          "total" => page.total_chars
        },
        next_offset: page.next_offset,
        content: %{
          "tool" => "read_chapter",
          "chapter_id" => chapter.id,
          "base_hash" => chapter.base_hash,
          "segments" => RequestIR.json_value(page.segments)
        }
      }

      {"read_chapter", args, "tools/v1", observation}
    end

    first = read.(0, "first-body")
    last = read.(6_000, "last-body")
    {unsupplied, partial} = request([last])
    {_, full} = request([first, last])

    args = %{"chapter_id" => chapter.id, "base_hash" => chapter.base_hash}
    append = Map.merge(args, %{"mode" => "append", "body" => "续写。"})
    replace = Map.merge(args, %{"mode" => "replace_scope", "body" => "新章。"})
    [first_ref | _] = ProseRevision.references(chapter)

    local =
      Map.merge(args, %{
        "mode" => "replace_segments",
        "items" => [%{"target_segment_refs" => [first_ref], "body" => "换句。"}]
      })

    assert {:error, :prose_read_required} =
             ProseTool.prepare_revision(append, chapter, unsupplied)

    assert {:error, :prose_read_required} = ProseTool.prepare_revision(replace, chapter, partial)
    assert {:error, :prose_read_required} = ProseTool.prepare_revision(local, chapter, partial)

    for {input, actual, expected} <- [
          {append, partial, ["observation:last-body"]},
          {replace, full, ["observation:first-body", "observation:last-body"]},
          {local, full, ["observation:first-body"]}
        ] do
      assert {:ok, plan} = ProseTool.prepare_revision(input, chapter, actual)
      assert plan["observation_refs"] == expected
      assert {:ok, current} = ProseCandidate.build(plan, [])
      assert current["schema_version"] == "prose-candidate/v3"
      assert ProseCandidate.qualified?(current)
      refute ProseCandidate.qualified?(Map.delete(current, "schema_version"))
      refute ProseCandidate.qualified?(Map.put(current, "schema_version", "prose-candidate/v2"))
      refute ProseCandidate.qualified?(Map.delete(current, "material_basis"))
      refute ProseCandidate.qualified?(Map.delete(current, "observation_refs"))
    end

    assert {:error, :stale_prose_base} =
             ProseTool.prepare_revision(Map.put(append, "base_hash", "old-base"), chapter, full)
  end
end

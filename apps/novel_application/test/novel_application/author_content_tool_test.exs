defmodule NovelApplication.AuthorContentToolTest do
  use ExUnit.Case, async: true

  alias NovelApplication.{AgentTools, AuthorContentTool, AuthorInput, SessionHistory}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.MessageCoverage
  alias NovelDomain.AuthorLiteral

  @run %{
    work_id: "work",
    session_id: "session",
    run_id: "run",
    parent_turn_ref: "turn"
  }
  @ref "author_input:turn"

  defp author(text, ref \\ @ref) do
    RequestIR.message(:user, :author, [RequestIR.text_block(text)], %{source_refs: [%{ref: ref}]})
  end

  defp request(messages) do
    source =
      RequestIR.new(%{
        context_scope: :session,
        run: @run,
        system: RequestIR.system_envelope("创作"),
        messages:
          MessageCoverage.annotate(
            [
              RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")])
              | messages
            ],
            @run
          ),
        tools: AgentTools.specs()
      })

    assert {:ok, selected} = RequestIR.Transcript.select_supply(source)
    {source, selected}
  end

  defp args(type, fields, payload \\ %{}, ref \\ @ref) do
    %{
      "artifact_type" => type,
      "author_content_source_ref" => ref,
      "source_fields" => fields,
      "payload" => payload
    }
  end

  test "人物原文登记实际声明与业务字段一致，路由元数据不混入原文" do
    text = "原样登记这四项到正式人物档案，不要扩写：姓名：阿禾；身份：卖药人；叙事角色：主角；简介：父亲三年前入山失踪。"

    input =
      args(
        "character_seed",
        %{
          "name" => %{"quote" => "阿禾"},
          "role" => %{"quote" => "卖药人"},
          "summary" => %{"quote" => "父亲三年前入山失踪。"}
        },
        %{"narrative_role" => "PROTAGONIST"}
      )
      |> Map.put("registration_request", %{"source_ref" => @ref, "quote" => "原样登记这四项到正式人物档案"})

    spec = AgentTools.specs()
    call = %{name: "register_author_content", arguments: input}
    assert :ok = NovelCommon.Contracts.ToolArgumentSchema.validate(call, spec)

    invalid = %{call | arguments: put_in(input, ["payload", "mode"], "create")}
    assert {:error, issues} = NovelCommon.Contracts.ToolArgumentSchema.validate(invalid, spec)

    assert Enum.any?(
             issues,
             &(&1["path"] == ["payload", "mode"] and &1["rule"] == "additionalProperties")
           )

    invalid = %{
      call
      | arguments: put_in(input, ["source_fields", "narrative_role"], %{"quote" => "主角"})
    }

    assert {:error, _} = NovelCommon.Contracts.ToolArgumentSchema.validate(invalid, spec)

    assert {:ok, payload, proof} =
             AuthorContentTool.materialize(
               Map.delete(input, "registration_request"),
               %{ref: @ref, text: text},
               text,
               "work",
               "session"
             )

    assert payload == %{
             "name" => "阿禾",
             "role" => "卖药人",
             "narrative_role" => "PROTAGONIST",
             "summary" => "父亲三年前入山失踪。"
           }

    assert :ok = AuthorLiteral.verify(payload, text, proof)
  end

  test "概况标签是原样的一段文字，只有设定标签才是多项选择" do
    tags = "奇幻、  江湖 / 奇幻"
    text = "把这些标签原样登记：" <> tags
    profile = args("work_profile", %{"tags" => %{"quote" => tags}})
    instruction = %{"source_ref" => @ref, "quote" => text}

    literal = %{
      name: "register_author_content",
      arguments: Map.put(profile, "registration_request", instruction)
    }

    assert :ok = NovelCommon.Contracts.ToolArgumentSchema.validate(literal, AgentTools.specs())
    array = put_in(profile, ["source_fields", "tags"], [%{"quote" => tags}])

    assert {:error, _} =
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{literal | arguments: Map.put(array, "registration_request", instruction)},
               AgentTools.specs()
             )

    assert {:error, :invalid_author_selection} =
             AuthorContentTool.materialize(
               array,
               %{ref: @ref, text: text},
               text,
               "work",
               "session"
             )

    assert {:ok, %{"tags" => ^tags} = payload, proof} =
             AuthorContentTool.materialize(
               profile,
               %{ref: @ref, text: text},
               text,
               "work",
               "session"
             )

    assert :ok = AuthorLiteral.verify(payload, text, proof)
    assert {:ok, %{tags: ^tags}} = NovelDomain.WorkProfile.changes(payload, :author)

    setting =
      args("world_setting", %{"content" => %{"quote" => tags}, "tags" => [%{"quote" => "江湖"}]}, %{
        "category" => "world_rule"
      })

    assert :ok =
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{literal | arguments: Map.put(setting, "registration_request", instruction)},
               AgentTools.specs()
             )

    assert {:ok, %{"tags" => ["江湖"]}, _} =
             AuthorContentTool.materialize(
               setting,
               %{ref: @ref, text: text},
               text,
               "work",
               "session"
             )

    assert {:error, :invalid_author_selection} =
             AuthorContentTool.materialize(
               put_in(setting, ["source_fields", "tags"], %{"quote" => tags}),
               %{ref: @ref, text: text},
               text,
               "work",
               "session"
             )
  end

  test "全书规划保留作者数字原文，非法或混入未声明字段的提案不交付" do
    text = "我打算写3卷。"
    input = args("work_profile", %{"planned_volumes" => %{"quote" => "3"}}, %{})

    assert {:ok, payload, proof} =
             AuthorContentTool.materialize(
               input,
               %{ref: @ref, text: text},
               text,
               "work",
               "session"
             )

    assert payload == %{"planned_volumes" => "3"}
    assert :ok = AuthorLiteral.verify(payload, text, proof)

    for invalid <- [
          %{"planned_volumes" => 0},
          %{"target_length" => 1.5},
          %{"serial_form" => "  "},
          %{"title" => "秋声", "volumes" => 2}
        ] do
      result =
        AgentTools.execute(
          "propose_work_profile",
          Map.put(invalid, "request_confirmation", false),
          "plan",
          @run
        )

      assert result.artifact == nil
      assert result.observation.content["error_code"] == "invalid_work_profile"
    end
  end

  test "short original references retain CRLF and blank lines, rejecting wrong source and backwards range" do
    alias NovelApplication.VerbatimSource
    alias NovelDomain.AuthorSelection

    text = "  第一段🙂\r\n\r\n第二段。\n尾 "
    source = %{input: %{text: text}, parts: VerbatimSource.parts("S1", text)}
    assert Map.keys(source.parts) |> Enum.sort() == ~w(S1P1 S1P3 S1P4)

    assert {:ok, selector} =
             VerbatimSource.selector(source, %{"ref" => "S1P1", "end_ref" => "S1P3"}, false)

    assert {:ok, "  第一段🙂\r\n\r\n第二段。\n", _} = AuthorSelection.select(text, selector, [])
    assert {:ok, tail} = VerbatimSource.selector(source, %{"ref" => "S1P4"}, false)
    assert {:ok, "尾 ", _} = AuthorSelection.select(text, tail, [])

    for invalid <- [
          %{"ref" => "S2P1"},
          %{"ref" => "S1P3", "end_ref" => "S1P1"},
          %{"ref" => "S1P1", "end_ref" => "S1P1"},
          %{"lines" => [1, 3]},
          %{"byte_range" => [0, 12]},
          %{"whole" => true}
        ] do
      assert {:error, :invalid_author_selection} = VerbatimSource.selector(source, invalid, false)
    end

    assert {:ok, %{"whole" => true}} = VerbatimSource.selector(source, %{"whole" => true}, true)
  end

  test "duplicate quote feedback names the actual overlapping occurrences without choosing one" do
    alias NovelApplication.VerbatimSource
    alias NovelDomain.AuthorSelection
    text = "前灯灯灯后"
    source = %{input: %{text: text}, parts: VerbatimSource.parts("S1", text)}

    assert {:error, {:ambiguous_author_selection, []}} =
             VerbatimSource.selector(source, %{"quote" => "灯灯"}, false)

    assert %{matches: matches, truncated: false} = VerbatimSource.matches("S1", text, "灯灯")
    assert map_size(matches) == 2
    assert Map.values(matches) |> Enum.map(& &1.range) |> Enum.sort() == [[3, 9], [6, 12]]

    for {ref, _match} <- matches do
      assert {:error, :invalid_author_selection} =
               VerbatimSource.selector(source, %{"ref" => ref}, false)

      # The actual error observation, not a guessed position, must supply the recovered match.
      assert {:ok, selector} =
               VerbatimSource.selector(
                 %{source | parts: Map.merge(source.parts, matches)},
                 %{"ref" => ref},
                 false
               )

      assert {:ok, "灯灯", _} = AuthorSelection.select(text, selector, [])
    end

    assert %{truncated: true, matches: many} =
             VerbatimSource.matches("S1", String.duplicate("灯", 20), "灯")

    assert map_size(many) == 12
  end

  test "materialize exact distinct chapter spans including CRLF, whitespace and the original last line" do
    text = "请登记两章\r\n  第一章正文🙂  \r\n\r\n第二章正文。\r\n末行 "
    {unsupplied, selected} = request([author(text)])

    assert {:error, :author_source_required} =
             AuthorInput.supplied_author_source(unsupplied, @ref)

    assert {:ok, source} = AuthorInput.supplied_author_source(selected, @ref)
    assert source.text == text

    for {range, expected} <- [{[2, 3], "  第一章正文🙂  \r\n\r\n"}, {[4, 5], "第二章正文。\r\n末行 "}] do
      input =
        args("prose_fragment", %{"body" => %{"lines" => range}}, %{
          "mode" => "create",
          "target" => %{"kind" => "opening", "volume_title" => "一卷", "chapter_title" => "一章"}
        })

      assert {:ok, payload, proof} =
               AuthorContentTool.materialize(input, source, text, "work", "session")

      assert payload["body"] == expected
      assert :ok = AuthorLiteral.verify(payload, text, proof)

      assert {:error, :author_source_changed} =
               AuthorLiteral.verify(Map.put(payload, "body", String.trim(expected)), text, proof)

      assert {:error, :author_source_changed} = AuthorLiteral.verify(payload, text <> "x", proof)
    end

    assert {:error, :author_source_changed} =
             AuthorContentTool.materialize(
               args("world_setting", %{"content" => %{"whole" => true}}),
               source,
               "model replacement",
               "work",
               "session"
             )
  end

  test "同一引文出现多次可指定出现次序，重叠字节也保持准确" do
    text = "灯影。灯灯灯。"

    choose = fn n ->
      AuthorLiteral.materialize(
        "world_setting",
        %{},
        %{"content" => %{"quote" => "灯灯", "occurrence" => n}},
        text
      )
    end

    assert {:ok, %{"content" => "灯灯"}, [%{"start_byte" => 12, "end_byte" => 18}]} = choose.(2)
    assert {:error, :invalid_author_selection} = choose.(3)
    assert {:error, :invalid_author_selection} = choose.(0)
  end

  test "a free generated body, wrong author source and ambiguous or invalid byte selection cannot register" do
    text = "甲甲甲\r\n设定原文"
    {_, selected} = request([author(text)])
    assert {:ok, source} = AuthorInput.supplied_author_source(selected, @ref)

    assert {:error, :author_source_required} =
             AuthorInput.supplied_author_source(selected, "author_input:missing")

    assert {:error, :invalid_author_selection} =
             AuthorLiteral.materialize(
               "prose_fragment",
               %{"mode" => "create", "body" => "invented"},
               %{"body" => %{"whole" => true}},
               text
             )

    assert {:error, {:ambiguous_author_selection, ["content"]}} =
             AuthorLiteral.materialize(
               "world_setting",
               %{},
               %{"content" => %{"quote" => "甲甲"}},
               text
             )

    assert {:error, :invalid_author_selection} =
             AuthorLiteral.materialize(
               "world_setting",
               %{},
               %{"content" => %{"byte_range" => [1, 3]}},
               text
             )

    assert {:error, :invalid_author_selection} =
             AuthorLiteral.materialize(
               "character_seed",
               %{"name" => "model name"},
               %{"summary" => %{"whole" => true}},
               text
             )

    assert {:ok, _, _} =
             AuthorContentTool.materialize(
               args("world_setting", %{"content" => %{"whole" => true}}),
               source,
               text,
               "work",
               "session"
             )

    result =
      AgentTools.execute(
        "register_author_content",
        args("world_setting", %{"content" => %{"whole" => true}}, %{}, "author_input:missing"),
        "bad",
        %{work_id: "work", session_id: "session", turn_id: "turn", actual_request: selected}
      )

    assert result.artifact == nil
    assert result.observation.content["error_code"] == "author_source_required"

    generated =
      AgentTools.execute(
        "propose_character",
        %{
          "name" => "生成",
          "request_confirmation" => false,
          "origin" => "author_verbatim",
          "author_source" => %{"version" => 1},
          "used_materials" => []
        },
        "generic",
        %{work_id: "work", turn_id: "turn"}
      )

    refute Map.has_key?(generated.artifact["payload"], "origin")
    refute Map.has_key?(generated.artifact["payload"], "author_source")
  end

  test "a rule replacement can select literal new text without treating its target as author prose" do
    text = "请替代原规则：钟响  两声。"
    {_, selected} = request([author(text)])
    assert {:ok, source} = AuthorInput.supplied_author_source(selected, @ref)
    target = %{"observation_ref" => "observation:rule", "source_ref" => "memory:rule"}

    input =
      args("world_setting", %{"content" => %{"quote" => "钟响  两声。"}}, %{
        "category" => "world_rule",
        "replacement" => target
      })

    misplaced =
      input
      |> Map.put("replacement", target)
      |> Map.update!("payload", &Map.delete(&1, "replacement"))

    assert {:error, :invalid_author_registration_fields} =
             AuthorContentTool.materialize(misplaced, source, text, "work", "session")

    assert {:ok, payload, proof} =
             AuthorContentTool.materialize(input, source, text, "work", "session")

    assert payload["content"] == "钟响  两声。"
    assert payload["replacement"] == target
    assert :ok = AuthorLiteral.verify(payload, text, proof)
  end

  test "literal character revision selects only changed author text and keeps target routing separate" do
    text = "将沈砚的简介改为：热心  掌柜。"
    {_, selected} = request([author(text)])
    assert {:ok, source} = AuthorInput.supplied_author_source(selected, @ref)
    target = %{"observation_ref" => "observation:person", "source_ref" => "character:person"}

    input =
      args("character_seed", %{"summary" => %{"quote" => "热心  掌柜。"}}, %{"revision" => target})

    assert {:ok, payload, proof} =
             AuthorContentTool.materialize(input, source, text, "work", "session")

    assert payload == %{"summary" => "热心  掌柜。", "revision" => target}
    assert :ok = AuthorLiteral.verify(payload, text, proof)
  end

  test "structured original fields and local replacements use the same exact source mechanism" do
    text = "人物沈砚，爱喝茶。\n别名阿砚。\n  雨落无声。 \n新句。"

    assert {:ok, payload, spans} =
             AuthorLiteral.materialize(
               "character_seed",
               %{"narrative_role" => "SUPPORTING"},
               %{
                 "name" => %{"quote" => "沈砚"},
                 "summary" => %{"quote" => "爱喝茶。"},
                 "aliases" => [%{"quote" => "阿砚"}]
               },
               text
             )

    assert payload["name"] == "沈砚" and payload["summary"] == "爱喝茶。" and
             payload["aliases"] == ["阿砚"]

    assert :ok =
             AuthorLiteral.verify(payload, text, %{
               "version" => 1,
               "message_hash" => AuthorLiteral.hash(text),
               "spans" => spans
             })

    metadata = %{
      "mode" => "replace_segments",
      "items" => [
        %{"operation" => "replace_range", "target_segment_refs" => ["t1", "b1"]},
        %{"operation" => "replace_text", "target_segment_refs" => ["t2"]}
      ]
    }

    assert {:ok, replacement, proof} =
             AuthorLiteral.materialize(
               "prose_fragment",
               metadata,
               %{"items" => [%{"lines" => [3, 3]}, %{"lines" => [4, 4]}]},
               text
             )

    assert Enum.map(replacement["items"], & &1["body"]) == ["  雨落无声。 \n", "新句。"]

    assert :ok =
             AuthorLiteral.verify(replacement, text, %{
               "version" => 1,
               "message_hash" => AuthorLiteral.hash(text),
               "spans" => proof
             })
  end

  test "only complete actual historical author pages qualify, not a directory, a partial page or an assistant quotation" do
    ref = "author_input:old"
    text = String.duplicate("旧原文。\r\n", 1800) <> "末行 "
    locator = %{run_id: "old-run", run_sequence: 1}

    row = %{
      "role" => "user",
      "provenance" => "author",
      "blocks" => [%{"type" => "text", "text" => text}],
      "source_refs" => [%{"ref" => ref}],
      canonical_ref: Map.merge(@run, locator)
    }

    pages =
      Stream.unfold(0, fn
        nil ->
          nil

        offset ->
          assert {:ok, page} = SessionHistory.history_page([row], locator, offset)
          {page, page.next_offset}
      end)
      |> Enum.to_list()

    assert length(pages) > 1

    exchanges =
      Enum.with_index(pages, 1)
      |> Enum.flat_map(fn {page, i} ->
        call = "history-#{i}"

        [
          RequestIR.message(:assistant, :model, [
            RequestIR.tool_call_block(
              "session_message_read",
              %{"run_id" => "old-run", "run_sequence" => 1, "offset" => page.content["offset"]},
              call
            )
          ]),
          RequestIR.message(:tool, :tool_result, [
            RequestIR.Observation.block(
              call,
              Map.put(
                page,
                :versions,
                RequestIR.Observation.version_binding(call, page.source_version)
              )
            )
          ])
        ]
      end)

    {_, partial} = request([author("登记先前原文") | Enum.take(exchanges, 2)])
    assert {:error, :author_source_required} = AuthorInput.supplied_author_source(partial, ref)
    {_, complete} = request([author("登记先前原文") | exchanges])
    assert {:ok, %{ref: ^ref, text: ^text}} = AuthorInput.supplied_author_source(complete, ref)
    assert Map.has_key?(AuthorInput.supplied_sources(complete), @ref)
    assert AuthorInput.supplied_sources(complete)[ref] == %{ref: ref, text: text}
    refute Map.has_key?(AuthorInput.supplied_sources(partial), ref)

    {_, quoted} =
      request([
        author("登记先前原文"),
        RequestIR.message(:assistant, :model, [RequestIR.text_block(text)], %{
          source_refs: [%{ref: ref}]
        })
      ])

    assert {:error, :author_source_required} = AuthorInput.supplied_author_source(quoted, ref)
    refute Map.has_key?(AuthorInput.supplied_sources(quoted), ref)
  end
end

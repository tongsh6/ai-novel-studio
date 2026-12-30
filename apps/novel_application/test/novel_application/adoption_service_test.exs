defmodule NovelApplication.AdoptionServiceTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Stub

  alias NovelApplication.{
    AdoptionService,
    AuthoringAgent,
    ReadingProjectionService,
    WorkService
  }

  alias NovelPersistence.Repo

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    prev_provider = Application.get_env(:novel_agent, :provider)
    Application.put_env(:novel_agent, :provider, default: :stub)
    Stub.clear_handler()

    on_exit(fn ->
      Stub.clear_handler()
      if prev_provider, do: Application.put_env(:novel_agent, :provider, prev_provider)
      Sandbox.stop_owner(pid)
    end)

    {:ok, work} = WorkService.create(%{title: "采纳门禁验证"})
    {:ok, _} = AuthoringAgent.subscribe(work.id)
    %{work: work}
  end

  defp delivery_request(work, session, reads \\ [], goal_version \\ 1) do
    alias NovelCommon.RequestIR
    alias NovelCommon.RequestIR.MessageCoverage

    run = %{
      work_id: work.id,
      session_id: session.id,
      run_id: "search-run",
      parent_turn_ref: "history-read",
      goal: %{"source_ref" => "author_input:history-read", "version" => goal_version}
    }

    messages =
      [
        RequestIR.message(:user, :author, [RequestIR.text_block("找一下以前那份稿")], %{
          source_refs: [%{ref: "author_input:history-read"}]
        })
      ] ++
        Enum.flat_map(reads, fn {args, observation} ->
          name = observation.content["tool"]

          version =
            if name == "read_delivery", do: "read_delivery/v4", else: "search_deliveries/v1"

          [
            RequestIR.message(:assistant, :model, [
              RequestIR.tool_call_block(name, args, observation.call_id, version)
            ]),
            RequestIR.message(:tool, :tool_result, [
              RequestIR.Observation.block(observation.call_id, observation)
            ])
          ]
        end)

    source =
      RequestIR.new(%{
        context_scope: :session,
        run: run,
        system: RequestIR.system_envelope("创作"),
        messages: MessageCoverage.annotate(messages, run),
        tools: NovelApplication.AgentTools.specs()
      })

    assert {:ok, selected} = RequestIR.Transcript.select_supply(source)

    %{
      selected
      | tools:
          Enum.flat_map(selected.tools, fn
            %{name: "search_deliveries"} ->
              [NovelApplication.DeliverySearch.spec(selected)]

            %{name: "read_delivery"} ->
              NovelApplication.DeliveryRead.supply(selected, [], [], nil)

            spec ->
              [spec]
          end)
    }
  end

  test "实际指定稿件分页只持有同一委托、同一原件与版本的续读标记", %{work: work} do
    alias NovelApplication.{AgentTools, WorkSessionService}
    alias NovelPersistence.DataCase
    body = String.duplicate("旧稿的渡口。\n", 1500) <> "最后一行。"

    {_, first} =
      DataCase.propose_fixture(work.id, DataCase.initial_prose_fixture(work.id, "同名渡口", body))

    {_, second} =
      DataCase.propose_fixture(work.id, DataCase.initial_prose_fixture(work.id, "同名渡口", "另一稿。"))

    {:ok, session} = WorkSessionService.create(work.id)
    {:ok, other} = WorkSessionService.create(work.id)
    first_ref = "artifact:" <> first["target_ref"]
    second_ref = "artifact:" <> second["target_ref"]
    query = %{"query" => "同名渡口"}

    context = %{
      work_id: work.id,
      session_id: session.id,
      actual_request: delivery_request(work, session)
    }

    read = fn args, scope -> AgentTools.execute("read_delivery", args, "read", scope) end
    refute Enum.any?(context.actual_request.tools, &(&1.name == "read_delivery"))

    assert %{observation: %{status: "unavailable"}} =
             read.(%{"artifact_ref" => first_ref}, context)

    assert %{observation: %{status: "ok"} = found} =
             AgentTools.execute("search_deliveries", query, "find", context)

    matched = [{query, found}]
    ready = %{context | actual_request: delivery_request(work, session, matched)}
    selector = %{"artifact_ref" => first_ref}
    assert %{observation: %{status: "partial"} = first_page} = read.(selector, ready)
    assert first_page.content["artifact_ref"] == first_ref
    refute Map.has_key?(first_page.content, "candidate_ref")
    cursor = first_page.content["next_cursor"]
    assert is_binary(cursor)
    assert is_integer(first_page.next_offset)

    wire =
      NovelCommon.RequestIR.Observation.block(first_page.call_id, first_page)
      |> NovelCommon.RequestIR.Content.structured_content()
      |> Jason.decode!()

    assert wire["data"]["next_cursor"] == cursor
    refute Map.has_key?(wire["data"], "next_offset")
    refute Map.has_key?(wire["data"]["content"], "next_offset")

    next = %{
      context
      | actual_request: delivery_request(work, session, matched ++ [{selector, first_page}])
    }

    assert %{observation: %{status: state} = second_page} = read.(%{"cursor" => cursor}, next)
    assert state in ["ok", "partial"]
    assert second_page.content["artifact_ref"] == first_ref
    assert second_page.content["version_ref"] == first_page.content["version_ref"]
    assert second_page.coverage["offset"] == first_page.next_offset

    for ref <- [first_ref, second_ref] do
      ending_args = %{"artifact_ref" => ref, "view" => "ending"}

      assert %{observation: %{content: %{"view" => "ending"} = content} = ending} =
               read.(ending_args, ready)

      assert ending.next_offset == nil

      assert String.ends_with?(
               Enum.map_join(content["segments"], & &1["text"]),
               if(ref == first_ref, do: "最后一行。", else: "另一稿。")
             )

      if ref == first_ref, do: assert(ending.coverage["offset"] > 0)
      scoped = delivery_request(work, session, matched ++ [{ending_args, ending}])

      assert NovelApplication.ProseInput.manuscript_read_coverage(
               scoped,
               ref,
               content["base_hash"]
             ) == nil
    end

    assert %{observation: %{status: "partial"} = sources} =
             read.(%{"artifact_ref" => first_ref, "view" => "sources"}, ready)

    assert sources.source_refs == [] and NovelApplication.MaterialSource.key(sources) == nil
    assert sources.omissions == [%{"reason" => "historical_material_detail_unavailable"}]
    refute Jason.encode!(sources.content) =~ "旧稿的渡口。"

    for args <- [
          %{"artifact_ref" => second_ref, "view" => "selection"},
          %{
            "artifact_ref" => second_ref,
            "view" => "sources",
            "version_ref" => first_page.content["version_ref"]
          },
          %{"cursor" => cursor, "view" => "ending"}
        ],
        do: assert(%{observation: %{status: "unavailable"}} = read.(args, next))

    for invalid <- [
          %{"cursor" => cursor, "artifact_ref" => second_ref},
          %{"artifact_ref" => first_ref, "offset" => 1},
          %{"candidate_ref" => first_ref},
          %{"artifact_ref" => second_ref, "version_ref" => first_page.content["version_ref"]}
        ] do
      assert %{observation: %{status: "unavailable"}} = read.(invalid, next)
    end

    changed = %{
      context
      | actual_request: delivery_request(work, session, matched ++ [{selector, first_page}], 2)
    }

    foreign = %{
      context
      | session_id: other.id,
        actual_request: delivery_request(work, other, matched ++ [{selector, first_page}])
    }

    for scope <- [changed, foreign] do
      assert %{observation: %{status: "unavailable"}} = read.(%{"cursor" => cursor}, scope)
    end
  end

  test "查找交付稿只按作者可见内容与真实交付时章号，不按内部引用和同名合并", %{work: work} do
    alias NovelApplication.{AgentTools, MaterialSource}
    alias NovelPersistence.{DataCase, WorkSessionRepo}

    fixture = fn title, body ->
      DataCase.initial_prose_fixture(work.id, title, body)
      |> Map.put(:source_tool_result_ref, "call:hidden-37")
    end

    {row, first} = DataCase.propose_fixture(work.id, fixture.("同名章", "空椅子在窗边。Blue  Lamp"))
    {_, second} = DataCase.propose_fixture(work.id, fixture.("同名章", "门前有37盏灯。"))

    {_, _hidden} =
      DataCase.propose_fixture(work.id, %{
        artifact_type: "world_setting",
        title: "别的设定",
        payload: %{
          "title" => "别的设定",
          "category" => "world_rule",
          "content" => "只有雨。",
          "material_basis" => [%{"ref" => "memory:internal-37"}]
        }
      })

    session = WorkSessionRepo.get_by_work(work.id, row.session_id)
    request = delivery_request(work, session)
    context = %{work_id: work.id, session_id: session.id, actual_request: request}
    query = %{"query" => "37"}

    assert %{observation: %{status: "ok"} = hit} =
             AgentTools.execute("search_deliveries", query, "visible", context)

    assert [%{"artifact_ref" => ref, "match_in" => "body", "snippet" => snippet}] =
             hit.content["matches"]

    assert ref == "artifact:" <> second["target_ref"]
    assert snippet =~ "37盏灯"
    assert hit.source_refs == []
    assert MaterialSource.key(hit) == nil

    assert %{observation: %{content: %{"matches" => [%{"artifact_ref" => ref}]}}} =
             AgentTools.execute(
               "search_deliveries",
               %{"query" => " BLUE  lamp "},
               "literal",
               context
             )

    assert ref == "artifact:" <> first["target_ref"]

    assert %{observation: %{content: %{"matches" => []}}} =
             AgentTools.execute("search_deliveries", %{"query" => "Blue Lamp"}, "space", context)

    assert %{observation: %{status: "ok"} = positions} =
             AgentTools.execute("search_deliveries", %{"chapter_seq" => 1}, "position", context)

    assert MapSet.new(Enum.map(positions.content["matches"], & &1["artifact_ref"])) ==
             MapSet.new(["artifact:" <> first["target_ref"], "artifact:" <> second["target_ref"]])

    assert Enum.all?(
             positions.content["matches"],
             &(&1["chapter_seq"] == 1 and &1["prospective_chapter"])
           )

    assert Enum.all?(positions.content["matches"], &(not Map.has_key?(&1, "match_in")))

    next = delivery_request(work, session, [{%{"chapter_seq" => 1}, positions}])

    [selected | _] =
      Enum.filter(
        hd(positions.content["matches"])["target_refs"],
        &String.starts_with?(&1, "chapter:")
      )

    assert %{observation: %{status: "ok", content: %{"matches" => [only]}}} =
             AgentTools.execute("search_deliveries", %{"target_ref" => selected}, "exact", %{
               context
               | actual_request: next
             })

    assert only["artifact_ref"] == hd(positions.content["matches"])["artifact_ref"]

    schema = NovelCommon.RequestIR.Tools.tool_specs(next)

    assert :ok =
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{
                 name: "search_deliveries",
                 arguments: %{"query" => "空椅子", "target_ref" => selected}
               },
               schema
             )

    refute :ok ==
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{
                 name: "search_deliveries",
                 arguments: %{"chapter_seq" => 1, "target_ref" => selected}
               },
               schema
             )

    assert %{observation: %{status: "unavailable"}} =
             AgentTools.execute(
               "search_deliveries",
               %{"target_ref" => "chapter:unknown"},
               "bad",
               %{context | actual_request: next}
             )

    assert %{observation: %{status: "unavailable"}} =
             AgentTools.execute(
               "search_deliveries",
               %{"target_ref" => selected, "chapter_seq" => 1},
               "two",
               %{context | actual_request: next}
             )

    unknown = fixture.("第37章标题", "实际位置并未核清。")

    {_row, unknown_action} =
      DataCase.propose_fixture(
        work.id,
        update_in(unknown.payload, &Map.put(&1, "chapter_seq_complete", false))
      )

    assert %{
             observation: %{
               status: "partial",
               content: %{
                 "matches" => [],
                 "omissions" => [
                   %{"reason" => "historical_chapter_position_unknown", "count" => 1}
                 ]
               }
             }
           } =
             AgentTools.execute(
               "search_deliveries",
               %{"chapter_seq" => 37},
               "unknown-ordinal",
               context
             )

    assert %{
             observation: %{
               content: %{"matches" => [%{"artifact_ref" => unknown_ref, "match_in" => field}]}
             }
           } =
             AgentTools.execute(
               "search_deliveries",
               %{"query" => "第37章标题"},
               "title-literal",
               context
             )

    assert field in ["title", "chapter_title"]
    assert unknown_ref == "artifact:" <> unknown_action["target_ref"]
  end

  test "查找交付稿的续查只沿本次有效来源和同组版本，搜索不授读稿资格", %{work: work} do
    alias NovelApplication.{AgentTools, WorkSessionService}
    alias NovelPersistence.{DataCase, WorkSessionRepo}

    fixture = fn text ->
      %{
        artifact_type: "world_setting",
        title: "纸灯",
        payload: %{
          "title" => "纸灯",
          "category" => "world_rule",
          "content" => text,
          "material_basis" => []
        }
      }
    end

    rows = for i <- 1..21, do: DataCase.propose_fixture(work.id, fixture.("纸灯第#{i}份"))
    {row, _} = hd(rows)
    {:ok, session} = WorkSessionService.create(work.id)
    {_, later} = DataCase.propose_fixture(work.id, fixture.("纸灯另一方向"))
    query = %{"query" => "纸灯"}

    context = %{
      work_id: work.id,
      session_id: session.id,
      actual_request: delivery_request(work, session)
    }

    assert %{observation: %{status: "partial"} = page} =
             AgentTools.execute("search_deliveries", query, "page-one", context)

    assert length(page.content["matches"]) == 20
    assert is_binary(cursor = page.content["next_cursor"])
    next = delivery_request(work, session, [{query, page}])

    assert cursor in Enum.find(next.tools, &(&1.name == "search_deliveries")).input_schema[
             "properties"
           ]["cursor"]["enum"]

    schema = NovelCommon.RequestIR.Tools.tool_specs(next)

    assert :ok =
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{name: "search_deliveries", arguments: %{"cursor" => cursor}},
               schema
             )

    refute :ok ==
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{name: "search_deliveries", arguments: %{"cursor" => cursor, "query" => "纸灯"}},
               schema
             )

    refute :ok ==
             NovelCommon.Contracts.ToolArgumentSchema.validate(
               %{name: "search_deliveries", arguments: %{}},
               schema
             )

    assert %{observation: %{status: "ok"} = final} =
             AgentTools.execute("search_deliveries", %{"cursor" => cursor}, "page-two", %{
               context
               | actual_request: next
             })

    assert length(final.content["matches"]) == 2
    refute Map.has_key?(final.content, "next_cursor")
    refs = Enum.map(page.content["matches"] ++ final.content["matches"], & &1["artifact_ref"])

    assert MapSet.new(refs) ==
             MapSet.new(
               [later | Enum.map(rows, &elem(&1, 1))],
               &("artifact:" <> &1["target_ref"])
             )

    current_source =
      Enum.find(
        page.content["matches"] ++ final.content["matches"],
        &(&1["artifact_ref"] == "artifact:" <> later["target_ref"])
      )["source_ref"]

    assert %{observation: %{status: "ok", content: %{"matches" => [only]}}} =
             AgentTools.execute(
               "search_deliveries",
               %{"source_ref" => current_source},
               "source",
               %{context | actual_request: next}
             )

    assert only["artifact_ref"] == "artifact:" <> later["target_ref"]

    old_session = WorkSessionRepo.get_by_work(work.id, row.session_id)
    changed_goal = delivery_request(work, session, [{query, page}], 2)
    foreign_scope = delivery_request(work, old_session, [{query, page}])

    for request <- [changed_goal, foreign_scope] do
      assert %{observation: %{status: "unavailable"}} =
               AgentTools.execute("search_deliveries", %{"cursor" => cursor}, "wrong-context", %{
                 context
                 | actual_request: request
               })
    end

    assert %{observation: %{status: "unavailable"}} =
             AgentTools.execute(
               "search_deliveries",
               %{"cursor" => cursor, "query" => "其他"},
               "mixed",
               %{context | actual_request: next}
             )

    DataCase.propose_fixture(work.id, fixture.("纸灯新的交付"))

    assert %{
             observation: %{
               status: "unavailable",
               content: %{"error_code" => "delivery_search_changed"}
             }
           } =
             AgentTools.execute("search_deliveries", %{"cursor" => cursor}, "changed", %{
               context
               | actual_request: next
             })
  end

  test "按历史内容定位跨会话同名原稿，读取已决定稿不授予再次写入权限", %{work: work} do
    alias NovelApplication.{AgentTools, MaterialSource, WorkArchiveService, WorkSessionService}
    alias NovelPersistence.{AdoptionRepository, DataCase}

    artifact = fn content ->
      %{
        artifact_type: "world_setting",
        title: "雾灯",
        payload: %{
          "title" => "雾灯",
          "category" => "world_rule",
          "content" => content,
          "material_basis" => []
        }
      }
    end

    {source, first} = DataCase.propose_fixture(work.id, artifact.("雾灯照旧渡口。"))
    agree = DataCase.delivery_decision_fixture(work.id, source.session_id, first)
    assert {:ok, %{"action_status" => "adopted"}} = agree.()
    {:ok, second_session} = WorkSessionService.create(work.id)
    {second_row, second} = DataCase.propose_fixture(work.id, artifact.("雾灯只在茶铺亮起。"))
    assert second_session.id == second_row.session_id

    {:ok, other} = WorkService.create(%{title: "别书"})
    {_, foreign} = DataCase.propose_fixture(other.id, artifact.("雾灯，另一部作品。"))

    assert {:error, :candidate_detail_unavailable} =
             AdoptionRepository.delivery_for_decision(work.id, foreign["target_ref"])

    assert {:ok, %{"outcome" => "accepted", "eligible_effects" => []}} =
             AdoptionRepository.delivery_for_decision(work.id, first["target_ref"])

    assert {:ok, %{"source_turn_ref" => source_turn, "pending" => true}} =
             AdoptionRepository.delivery_for_decision(work.id, second["target_ref"])

    assert source_turn == second_row.turn_id

    {:ok, current_session} = WorkSessionService.create(work.id)

    context = %{
      work_id: work.id,
      session_id: current_session.id,
      turn_id: "history-read",
      actual_request: delivery_request(work, current_session)
    }

    first_ref = "artifact:" <> first["target_ref"]
    second_ref = "artifact:" <> second["target_ref"]

    assert {:ok, %{deliveries: []}} = WorkSessionService.show(work.id, current_session.id)

    assert {:ok, %{deliveries: [first_delivery]}} =
             WorkSessionService.show(work.id, source.session_id)

    assert first_delivery["artifact_id"] == first["target_ref"]

    assert {:ok, %{deliveries: [second_delivery]}} =
             WorkSessionService.show(work.id, second_session.id)

    assert second_delivery["artifact_id"] == second["target_ref"]

    assert %{observation: %{status: "ok"} = result} =
             AgentTools.execute("search_deliveries", %{"query" => "雾灯"}, "search", context)

    assert result.source_refs == []

    assert MapSet.new(Enum.map(result.content["matches"], & &1["artifact_ref"])) ==
             MapSet.new([first_ref, second_ref])

    assert Enum.all?(result.content["matches"], &(not Map.has_key?(&1, "payload")))

    assert %{observation: %{status: "unavailable"}} =
             AgentTools.execute("search_deliveries", %{"query" => " "}, "no-inventory", context)

    assert %{observation: %{status: "unavailable"}} =
             AgentTools.execute("read_delivery", %{"query" => "雾灯"}, "retired-query", context)

    assert %{observation: %{status: "unavailable"}} =
             AgentTools.execute("read_archive", %{"facet" => "pending"}, "old-inventory", context)

    context = %{
      context
      | actual_request: delivery_request(work, current_session, [{%{"query" => "雾灯"}, result}])
    }

    assert %{observation: %{status: "ok"} = old} =
             AgentTools.execute("read_delivery", %{"artifact_ref" => first_ref}, "old", context)

    assert old.content["decision_state"] == "accepted"
    assert old.content["source_session_id"] == source.session_id
    assert [%{"data" => %{"payload" => %{"content" => "雾灯照旧渡口。"}}}] = old.content["facts"]
    assert MaterialSource.key(old) == nil

    assert %{observation: %{status: "ok"} = current} =
             AgentTools.execute(
               "read_delivery",
               %{"artifact_ref" => second_ref},
               "current",
               context
             )

    assert current.content["decision_state"] == "pending"
    assert current.content["source_session_id"] == second_session.id
    assert [%{"data" => %{"payload" => %{"content" => "雾灯只在茶铺亮起。"}}}] = current.content["facts"]
    assert {:delivery, ^second_ref} = MaterialSource.key(current)

    for {ref, state} <- [{first_ref, "accepted"}, {second_ref, "pending"}] do
      assert %{observation: %{status: "ok"} = history} =
               AgentTools.execute(
                 "read_delivery",
                 %{"artifact_ref" => ref, "view" => "result"},
                 "result-check",
                 context
               )

      assert [%{"data" => %{"decision_state" => ^state}}] = history.content["facts"]
      assert history.source_refs == [] and MaterialSource.key(history) == nil
      refute Jason.encode!(history.content) =~ "雾灯照旧渡口。"
      refute Jason.encode!(history.content) =~ "雾灯只在茶铺亮起。"
      refute Map.has_key?(history.content, "version_ref")

      assert %{observation: %{status: "unavailable"}} =
               AgentTools.execute(
                 "read_delivery",
                 %{"artifact_ref" => ref, "view" => "ending"},
                 "wrong-view",
                 context
               )
    end

    assert [%{content: "雾灯照旧渡口。"}] = NovelPersistence.WorkArchiveRepo.rules(work.id)

    assert [still_pending] =
             Enum.filter(AdoptionRepository.delivery_history(work.id).deliveries, & &1["pending"])

    assert still_pending["artifact_id"] == second["target_ref"]

    assert WorkArchiveService.read(work.id, "pending") ==
             {:error, {:unknown_facet, "pending", WorkArchiveService.facets()}}

    text = "茶铺那份雾灯规则原样入档。"
    test = self()

    decision = fn id ->
      %{
        id: id,
        name: "apply_author_answer",
        arguments: %{
          "author_input_ref" => "author_input:use-old-rule",
          "artifact_ref" => second_ref,
          "action_type" => "accept",
          "decision_quote" => text
        }
      }
    end

    Stub.set_handler(fn request ->
      ids = NovelCommon.RequestIR.call_ids(request.messages)

      calls =
        cond do
          "after-read" in ids ->
            send(
              test,
              {:receipt, NovelCommon.RequestIR.Observation.visible_observations(request)}
            )

            []

          "actual-original" in ids ->
            [decision.("after-read")]

          "before-read" in ids ->
            [
              %{
                id: "actual-original",
                name: "read_delivery",
                arguments: %{"artifact_ref" => second_ref}
              }
            ]

          "find-rule" in ids ->
            [decision.("before-read")]

          true ->
            assert "search_deliveries" in Enum.map(request.tools, & &1.name)

            refute Enum.any?(request.tools, &(&1.name == "read_delivery"))
            [%{id: "find-rule", name: "search_deliveries", arguments: %{"query" => "雾灯"}}]
        end

      {:ok, %{content: if(calls == [], do: "已办理。", else: ""), tool_calls: calls}}
    end)

    run_turn(%{
      work_id: work.id,
      session_id: current_session.id,
      turn_id: "use-old-rule",
      text: text
    })

    assert_receive {:receipt, observations}, 5_000

    assert Enum.find(observations, &(&1.call_id == "before-read")).content["error_code"] ==
             "author_source_required"

    assert Enum.find(observations, &(&1.call_id == "after-read")).content["action_status"] ==
             "adopted"

    assert Enum.sort(Enum.map(NovelPersistence.WorkArchiveRepo.rules(work.id), & &1.content)) ==
             Enum.sort(["雾灯照旧渡口。", "雾灯只在茶铺亮起。"])

    assert {:ok, %{deliveries: [referenced]}} =
             WorkSessionService.show(work.id, current_session.id)

    assert referenced["artifact_id"] == second["target_ref"]
    assert referenced["outcome"] == "accepted"
  end

  test "只交稿时档案只能查阅，作者在主对话明确采用后能立即回读且重放不重复写入",
       %{
         work: work
       } do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "read-empty-structure",
                 name: "read_archive",
                 arguments: %{"facet" => "structure"}
               }
             ]
           }}

        2 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               first_prose_call(work.id, "call-prose-1", "初入雾港", "浓雾吞没了石阶，陆沉提灯走向码头的钟楼。")
             ]
           }}

        3 ->
          {:ok, %{content: "请审阅第一章正文候选。", tool_calls: []}}
      end
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "写第一章"})
    assert turn.turn_result["deliveries"] == []

    assert [pending] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert pending["source_turn_ref"] == turn.turn_id
    art_id = pending["artifact_id"]

    assert {:error, :adoption_action_unavailable} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "accept:missing",
               "target_ref" => "missing",
               "source_turn_ref" => turn.turn_id
             })

    assert {:error, :adoption_action_unavailable} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "accept:#{art_id}",
               "target_ref" => art_id,
               "source_turn_ref" => "another-discussion"
             })

    assert {:error, :adoption_action_unavailable} =
             AdoptionService.handle_action(work.id, turn.session_id, %{
               "action_type" => "accept",
               "action_id" => "not-offered",
               "target_ref" => art_id,
               "source_turn_ref" => turn.turn_id
             })

    for action <- pending["eligible_effects"],
        action["action_type"] in ~w(accept edit_then_accept discard) do
      input =
        if action["action_type"] == "edit_then_accept",
          do: Map.put(action, "payload", %{"edited_content" => "不应由档案写入。"}),
          else: action

      assert {:error, :adoption_action_unavailable} =
               AdoptionService.handle_action(work.id, turn.session_id, input)
    end

    assert ReadingProjectionService.chapter_directory(work.id) == []

    assert {:ok, view} = NovelApplication.WorkSessionService.show(work.id, turn.session_id)

    assert view.open_author_question_turn_results == []
    [original] = Enum.filter(view.deliveries, & &1["pending"])
    assert original["artifact_id"] == art_id
    assert original["payload"]["body"] == "浓雾吞没了石阶，陆沉提灯走向码头的钟楼。"
    refute Map.has_key?(original, "available_actions")
    refute Map.has_key?(original, "eligible_effects")

    action = Enum.find(pending["eligible_effects"], &(&1["action_type"] == "accept"))

    approve =
      NovelPersistence.DataCase.delivery_decision_fixture(work.id, turn.session_id, action)

    assert {:ok, %{"action_status" => "adopted", "duplicate" => false, "effect" => effect}} =
             approve.()

    chapter_id = effect["chapter_id"]

    assert {:ok, chapter} = ReadingProjectionService.chapter_content(chapter_id, work.id)
    assert chapter.content == "浓雾吞没了石阶，陆沉提灯走向码头的钟楼。"
    assert effect["source_hash"] == chapter.source_hash
    refute Map.has_key?(effect, "summary_targets")

    %{observation: page} =
      NovelApplication.AgentTools.execute(
        "read_chapter",
        %{"chapter_id" => chapter_id},
        "read",
        %{
          work_id: work.id
        }
      )

    assert page.status == "ok"
    assert page.content["summary"] =~ "初入雾港"
    refute page.content["summary"] =~ "【章摘要】"
    assert Enum.map_join(page.content["segments"], "", & &1["text"]) == chapter.content
    assert NovelCommon.RequestIR.Observation.usable?(page)

    assert {:ok, %{"duplicate" => true, "effect" => ^effect}} = approve.()
    assert Agent.get(step_counter, & &1) == 3
    Agent.stop(step_counter)
  end

  for mode <- [:together, :sequential, :conflict, :invalid] do
    test "一次明确授权的不同原件逐份办理，每份只报告自己的实际结果 #{mode}", %{work: work} do
      check_separate_decisions(work, unquote(mode))
    end
  end

  defp check_separate_decisions(work, mode) do
    alias NovelCommon.RequestIR
    alias NovelPersistence.DataCase
    alias NovelApplication.WorkArchiveService

    {_, person} =
      DataCase.propose_fixture(work.id, %{
        artifact_type: "character_seed",
        title: "许棠",
        payload: %{
          "mode" => "create",
          "profile_for" => %{"ref" => "character:" <> Ecto.UUID.generate()},
          "name" => "许棠",
          "summary" => "守夜学徒。",
          "material_basis" => []
        }
      })

    {row, action} =
      DataCase.propose_fixture(work.id, %{
        artifact_type: "world_setting",
        title: "雾灯",
        payload: %{
          "title" => "雾灯",
          "content" => "雾起时点灯。",
          "category" => "world_rule",
          "material_basis" => []
        }
      })

    author = self()
    text = "许棠小传和雾灯规则都按原稿采用，正文不动。"

    decide = fn id, target, type ->
      %{
        id: id,
        name: "apply_author_answer",
        arguments: %{
          "author_input_ref" => "author_input:adopt",
          "artifact_ref" => "artifact:" <> target["target_ref"],
          "action_type" => type,
          "decision_quote" => text
        }
      }
    end

    a = decide.("person", person, "accept")
    b = decide.("rule", action, "accept")

    Stub.set_handler(fn request ->
      ids = RequestIR.call_ids(request.messages)

      cond do
        "rule" in ids ->
          send(author, {:reply, RequestIR.Observation.visible_observations(request)})
          {:ok, %{content: "已核对。", tool_calls: []}}

        "person" in ids ->
          send(author, {:between, WorkArchiveService.characters(work.id)})
          {:ok, %{content: "", tool_calls: [b]}}

        "rule-original" in ids ->
          calls =
            case mode do
              :together -> [a, b]
              :sequential -> [a]
              :conflict -> [a, b, decide.("against", action, "discard")]
              :invalid -> [a, %{b | arguments: Map.put(b.arguments, "action_type", "unknown")}]
            end

          {:ok, %{content: "", tool_calls: calls}}

        "find-person" not in ids ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{id: "find-person", name: "search_deliveries", arguments: %{"query" => "许棠"}},
               %{id: "find-rule", name: "search_deliveries", arguments: %{"query" => "雾灯"}}
             ]
           }}

        true ->
          calls = [
            %{
              id: "person-original",
              name: "read_delivery",
              arguments: %{"artifact_ref" => "artifact:" <> person["target_ref"]}
            },
            %{
              id: "rule-original",
              name: "read_delivery",
              arguments: %{"artifact_ref" => "artifact:" <> action["target_ref"]}
            }
          ]

          {:ok, %{content: "", tool_calls: calls}}
      end
    end)

    run_turn(%{work_id: work.id, session_id: row.session_id, turn_id: "adopt", text: text})
    if mode == :sequential, do: assert_receive({:between, [%{name: "许棠"}]})
    assert_receive {:reply, observations}
    result = fn id -> Enum.find(observations, &(&1.call_id == id)).content end
    assert result.("person")["action_status"] == "adopted"
    assert result.("person")["target_artifact_ref"] == person["target_ref"]
    assert [%{name: "许棠"}] = WorkArchiveService.characters(work.id)

    if mode in [:invalid, :conflict] do
      assert result.("rule")["error_code"] ==
               if(mode == :invalid, do: "invalid_tool_arguments", else: "submission_conflict")

      if mode == :conflict,
        do: assert(result.("against")["error_code"] == "submission_conflict")

      assert {:ok, %{facts: []}} = WorkArchiveService.read(work.id, "rules")

      assert [_] =
               Enum.filter(
                 NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
                 & &1["pending"]
               )
    else
      assert %{"action_status" => "adopted"} = result.("rule")
      assert result.("rule")["target_artifact_ref"] == action["target_ref"]
      refute result.("rule")["decision_ref"] == result.("person")["decision_ref"]
      assert {:ok, %{facts: [_]}} = WorkArchiveService.read(work.id, "rules")

      assert [] =
               Enum.filter(
                 NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
                 & &1["pending"]
               )
    end
  end

  test "重议期间概况变化保留真实依据，原件手改可直接生效", %{
    work: work
  } do
    alias NovelApplication.{SessionHistory, WorkArchiveService}
    alias NovelPersistence.{AdoptionRepository, CreativeMaterialRepo, DataCase, InteractionRepo}

    {row, _} =
      DataCase.propose_fixture(work.id, %{
        artifact_type: "character_seed",
        title: "送信人",
        payload: %{"name" => "送信人"}
      })

    inbox = fn ->
      Enum.filter(
        AdoptionRepository.delivery_history(work.id).deliveries,
        & &1["pending"]
      )
    end

    [idea] = inbox.()

    action = fn entry, type ->
      Enum.find(entry["eligible_effects"], &(&1["action_type"] == type))
    end

    {_, profile} =
      DataCase.propose_fixture(work.id, %{
        artifact_type: "work_profile",
        payload: %{"title" => "潮汐", "premise" => "镇上最后一班船停航了。"}
      })

    author = self()
    step = :atomics.new(1, [])

    Stub.set_handler(fn request ->
      n = :atomics.add_get(step, 1, 1)

      if n in [1, 2] do
        send(author, {:waiting, n, self(), SessionHistory.supplied_formal_context_basis(request)})

        receive do
          :proceed -> :ok
        after
          5_000 -> flunk("author did not release request #{n}")
        end
      end

      if n == 1 do
        call = %{
          id: "late-letter",
          name: "propose_character",
          arguments: %{
            "name" => "阿芦",
            "summary" => "每天搭船送信。",
            "used_materials" => [],
            "request_confirmation" => false
          }
        }

        {:ok, %{content: "", tool_calls: [call]}}
      else
        {:ok, %{content: "送信人的去向留待商量。", tool_calls: []}}
      end
    end)

    scope = {work.id, row.session_id}
    handle = &AdoptionService.handle_action(work.id, row.session_id, &1)

    assert Enum.map(idea["eligible_effects"], & &1["action_type"]) == ["discard"]

    discuss = %{
      "action_type" => "discuss_candidate",
      "action_id" => "discuss_candidate:" <> idea["artifact_id"],
      "source_turn_ref" => idea["source_turn_ref"],
      "target_ref" => idea["artifact_id"],
      "discussion_submission_id" => "retired-review"
    }

    assert {:error, :adoption_action_unavailable} = handle.(discuss)

    assert {:ok, %{run_id: run}} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               session_id: row.session_id,
               turn_id: "review-1",
               text: "继续讨论刚才的送信人设定，拟一份新资料，不写入正式档案。"
             })

    assert_receive {:waiting, 1, first, basis}, 5_000

    assert {:ok, %{"action_status" => "adopted"}} =
             DataCase.delivery_decision_fixture(work.id, row.session_id, profile).()

    current = CreativeMaterialRepo.formal_context_basis(work.id)
    assert {:changed, ["profile"]} = CreativeMaterialRepo.formal_context_changes(basis, current)
    send(first, :proceed)

    assert_receive {:waiting, 2, second, _}, 5_000
    pending = inbox.()
    late = Enum.find(pending, &(&1["source_turn_ref"] == "review-1"))
    assert late["formal_context_basis"] == basis
    text = "雨里  灯亮了。\r\n她沿岸走了三十里。"
    edit = Map.put(action.(late, "edit_then_accept"), "payload", %{"edited_content" => text})
    assert {_, ^run} = owner = AuthoringAgent.runtime_owner(scope)
    assert {:error, :adoption_action_unavailable} = handle.(discuss)
    assert InteractionRepo.author_submission(scope, "retired-review") == nil
    assert AuthoringAgent.runtime_owner(scope) == owner
    assert InteractionRepo.author_submission(scope, "review-2") == nil
    assert inbox.() == pending
    assert WorkArchiveService.characters(work.id) == []
    send(second, :proceed)
    assert_receive {:turn_result, %{"turn_id" => "review-1", "status" => "completed"}}, 5_000

    ref = "artifact:" <> late["artifact_id"]

    assert {:ok, original} = AdoptionRepository.delivery_original(work.id, late["artifact_id"])
    assert {:ok, page} = WorkArchiveService.delivery_detail_page(original, 0)
    assert [%{"ref" => ^ref, "data" => data}] = page.facts
    refute Map.has_key?(data, "discussion_reason")
    refute Map.has_key?(data, "eligible_effects")
    refute Map.has_key?(data, "available_actions")

    assert {:ok, %{"changed_scopes" => ["profile"]}} =
             AdoptionRepository.delivery_original(work.id, late["artifact_id"])

    assert {:error, :adoption_action_unavailable} = handle.(edit)
    assert WorkArchiveService.characters(work.id) == []

    Stub.set_handler(fn ir ->
      ids = NovelCommon.RequestIR.call_ids(ir.messages)

      call =
        cond do
          "find-late-profile" not in ids ->
            %{id: "find-late-profile", name: "search_deliveries", arguments: %{"query" => "阿芦"}}

          "read-late-profile" in ids ->
            %{
              id: "confirm-late-profile",
              name: "ask_author",
              arguments: %{
                "mode" => "ask_and_wait",
                "after_answer" => "finish",
                "question" => "确认这一份人物资料",
                "replies" => [],
                "material_refs" => [ref],
                "confirmation_mode" => "each"
              }
            }

          true ->
            %{
              id: "read-late-profile",
              name: "read_delivery",
              arguments: %{"artifact_ref" => ref}
            }
        end

      {:ok, %{content: "", tool_calls: [call]}}
    end)

    assert {:ok, started} =
             AuthoringAgent.start_turn(%{
               work_id: work.id,
               session_id: row.session_id,
               text: "再看阿芦的资料，我要手改小传并确认。"
             })

    assert_receive {:turn_result, %{"author_question" => q}}, 5_000
    assert_receive {:turn_result, %{"status" => "awaiting_author"}}, 5_000
    assert q["material_refs"] == [ref]
    option = hd(q["options"])

    input = %{
      turn_id: "confirm-late-edited",
      text: option["label"],
      question_ref: q["question_ref"],
      target_ref: q["question_ref"],
      source_turn_ref: q["source_turn_ref"],
      action_id: "choice:#{q["question_ref"]}:1",
      candidate_ref: option["value"],
      expected_goal_version: q["goal_version"],
      profile_edit: %{
        "artifact_ref" => ref,
        "source_turn_ref" => option["candidate_effect"]["source_turn_ref"],
        "fields" => %{"summary" => text}
      }
    }

    assert {:ok, _} = AuthoringAgent.answer_question(started.run_id, input, scope)
    assert [%{name: "阿芦", summary: ^text}] = WorkArchiveService.characters(work.id)
    assert InteractionRepo.author_submission(scope, "review-2") == nil
  end

  test "edit_then_accept saves author edited content and discard writes nothing to canon", %{
    work: work
  } do
    {:ok, step_counter} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn _ir ->
      step = Agent.get_and_update(step_counter, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "read-empty-structure",
                 name: "read_archive",
                 arguments: %{"facet" => "structure"}
               }
             ]
           }}

        2 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               first_prose_call(work.id, "call-p1", "雨夜", "AI 原稿。"),
               %{
                 id: "call-c1",
                 name: "propose_character",
                 arguments: %{
                   "name" => "舍弃角色",
                   "summary" => "不会入库",
                   "used_materials" => [],
                   "request_confirmation" => false
                 }
               }
             ]
           }}

        3 ->
          {:ok, %{content: "已生成两项候选。", tool_calls: []}}
      end
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "起草并建人物"})
    assert turn.turn_result["deliveries"] == []

    assert [prose_art, char_art] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    accept = Enum.find(prose_art["eligible_effects"], &(&1["action_type"] == "accept"))

    approve =
      NovelPersistence.DataCase.delivery_decision_fixture(
        work.id,
        turn.session_id,
        accept,
        "作者亲手改写的定稿正文。"
      )

    assert {:ok, %{"effect" => %{"chapter_id" => chapter_id}}} = approve.()

    assert {:ok, %{content: "作者亲手改写的定稿正文。"}} =
             ReadingProjectionService.chapter_content(chapter_id, work.id)

    discard = %{
      "action_type" => "discard",
      "action_id" => "discard:#{char_art["artifact_id"]}",
      "target_ref" => char_art["artifact_id"],
      "source_turn_ref" => turn.turn_id
    }

    assert {:ok, %{"action_status" => "discarded"}} =
             NovelPersistence.DataCase.delivery_decision_fixture(
               work.id,
               turn.session_id,
               discard
             ).()

    assert NovelApplication.WorkArchiveService.characters(work.id) == []

    facts =
      NovelPersistence.InteractionRepo.committed_adoption_decisions(
        work.id,
        turn.session_id,
        [],
        []
      )

    by_outcome = Map.new(facts, &{&1["outcome"], &1})
    assert map_size(by_outcome) == 2
    edited_fact = by_outcome["edited_accepted"]
    assert edited_fact["edited_content"] == "作者亲手改写的定稿正文。"
    assert edited_fact["adopted_effect"]["chapter_id"] == chapter_id
    refute Map.has_key?(edited_fact["adopted_effect"], "prose_text")
    assert by_outcome["discarded"]["adopted_effect"] == nil
    assert Agent.get(step_counter, & &1) == 3

    # Actual later provider preparation consumes the committed decisions,
    # not a new model inference about the original proposal.
    Stub.set_handler(fn request ->
      supplied =
        for %{role: "scope_update", blocks: [%{content: %{"author_decisions" => decisions}}]} <-
              request.messages,
            decision <- decisions,
            do: decision

      assert MapSet.new(supplied) == MapSet.new(facts)
      {:ok, %{content: "已按你的决定继续讨论。", tool_calls: []}}
    end)

    assert {:ok, _} =
             run_turn(%{work_id: work.id, session_id: turn.session_id, text: "继续讨论刚才的决定。"})

    Agent.stop(step_counter)
  end

  test "each closed exchange delivers only its own candidate; author decisions during the run feed later requests",
       %{work: work} do
    author = self()
    {:ok, steps} = Agent.start_link(fn -> 0 end)

    Stub.set_handler(fn request ->
      step = Agent.get_and_update(steps, fn n -> {n + 1, n + 1} end)

      case step do
        1 ->
          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "candidate-a",
                 name: "propose_character",
                 arguments: %{
                   "name" => "沈砚",
                   "summary" => "第一版人物",
                   "used_materials" => [],
                   "request_confirmation" => false
                 }
               }
             ]
           }}

        2 ->
          send(author, {:waiting, self(), 2})

          receive do
            :proceed -> :ok
          after
            5_000 -> flunk("author did not release the second request")
          end

          {:ok,
           %{
             content: "另一种人物设定。",
             tool_calls: [
               %{
                 id: "candidate-b",
                 name: "propose_character",
                 arguments: %{
                   "name" => "沈砚",
                   "summary" => "第二版人物",
                   "used_materials" => [],
                   "request_confirmation" => false
                 }
               }
             ]
           }}

        3 ->
          assert Jason.encode!(request.messages) =~ "\"outcome\":\"accepted\""
          assert Jason.encode!(request.messages) =~ "candidate-a"
          send(author, {:waiting, self(), 3})

          receive do
            :proceed -> :ok
          after
            5_000 -> flunk("author did not release the third request")
          end

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "read-after-decision",
                 name: "read_archive",
                 arguments: %{"facet" => "characters"}
               }
             ]
           }}

        4 ->
          facts =
            for %{role: "scope_update", blocks: [%{content: %{"author_decisions" => decisions}}]} <-
                  request.messages,
                fact <- decisions,
                do: {fact["source_tool_result_ref"], fact["outcome"]}

          assert MapSet.new(facts) ==
                   MapSet.new([{"candidate-a", "accepted"}, {"candidate-b", "discarded"}])

          {:ok, %{content: "已按作者选择保留第一版。", tool_calls: []}}
      end
    end)

    assert {:ok, started} = AuthoringAgent.start_turn(%{work_id: work.id, text: "给我两个不同的人物版本。"})
    run_id = started.run_id
    session_id = started.session_id
    turn_id = started.turn_id

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "running",
                      "assistant_message" => %{"text" => ""} = message,
                      "deliveries" => [a]
                    }},
                   5_000

    refute Map.has_key?(message, "provider_call_ref")
    assert_receive {:waiting, worker_a, 2}, 5_000
    assert {_owner, ^run_id} = AuthoringAgent.runtime_owner({work.id, session_id})
    assert NovelApplication.WorkArchiveService.characters(work.id) == []

    assert [offered_a] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert offered_a["artifact_id"] == a["artifact_id"]
    assert offered_a["source_tool_result_ref"] == "candidate-a"

    accept = Enum.find(offered_a["eligible_effects"], &(&1["action_type"] == "accept"))

    assert {:ok, %{"action_status" => "adopted"}} =
             NovelPersistence.DataCase.delivery_decision_fixture(work.id, session_id, accept).()

    send(worker_a, :proceed)

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "running",
                      "assistant_message" => %{"text" => "另一种人物设定。"},
                      "deliveries" => [b]
                    }},
                   5_000

    assert_receive {:waiting, worker_b, 3}, 5_000
    assert b["artifact_id"] != a["artifact_id"]
    assert {_owner, ^run_id} = AuthoringAgent.runtime_owner({work.id, session_id})

    assert [offered_b] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert offered_b["artifact_id"] == b["artifact_id"]
    assert offered_b["source_tool_result_ref"] == "candidate-b"

    discard = Enum.find(offered_b["eligible_effects"], &(&1["action_type"] == "discard"))

    assert {:ok, %{"action_status" => "discarded"}} =
             NovelPersistence.DataCase.delivery_decision_fixture(work.id, session_id, discard).()

    send(worker_b, :proceed)

    assert_receive {:turn_result,
                    %{
                      "turn_id" => ^turn_id,
                      "status" => "completed",
                      "deliveries" => [],
                      "available_actions" => []
                    }},
                   5_000

    assert Agent.get(steps, & &1) == 4

    assert %{deliveries: deliveries} =
             NovelPersistence.AdoptionRepository.delivery_history(work.id)

    refute Enum.any?(deliveries, & &1["pending"])
    resolved = Enum.filter(deliveries, &(not &1["pending"]))

    assert MapSet.new(resolved, &{&1["artifact_id"], &1["outcome"]}) ==
             MapSet.new([{a["artifact_id"], "accepted"}, {b["artifact_id"], "discarded"}])

    assert [%{name: "沈砚", summary: "第一版人物"}] =
             NovelApplication.WorkArchiveService.characters(work.id)

    # Count actual stored candidate occurrences, not a deduplicated inbox projection.
    delivered =
      for row <- NovelPersistence.WorkSessionRepo.transcript(session_id),
          entry <- get_in(row.content, ["turn_result", "deliveries"]) || [],
          do: entry["artifact_id"]

    assert Enum.sort(delivered) == Enum.sort([a["artifact_id"], b["artifact_id"]])
  end

  test "章工作设计不是候选裁决，随整章交稿保留并在正式章历史回读", %{work: work} do
    {:ok, counter} = Agent.start_link(fn -> 0 end)
    target = %{"kind" => "opening", "volume_title" => "卷", "chapter_title" => "夜路"}

    design = %{
      "summary" => "夜里寻人",
      "scene_plans" => [
        %{"title" => "石桥", "goal" => "找到线索", "turn" => "听见来人"},
        %{"title" => "药房", "emotion" => "不安转为希望", "consequence" => "决定由北门离开"}
      ]
    }

    body = "桥下响起脚步。\n\n他在药房等到了那个人，随后由北门离开。"

    Stub.set_handler(fn ir ->
      spec = Enum.find(ir.tools, &(&1.name == "prepare_chapter_work"))

      if spec do
        assert Enum.sort(spec.input_schema["required"]) == ~w(design target used_materials)

        assert Enum.sort(Map.keys(spec.input_schema["properties"])) ==
                 ~w(design target used_materials)
      end

      outline = Enum.find(ir.tools, &(&1.name == "propose_outline"))
      refute Map.has_key?(outline.input_schema["properties"], "chapter_work")

      case Agent.get_and_update(counter, fn n -> {n + 1, n + 1} end) do
        1 ->
          assert spec

          assert Enum.any?(
                   spec.input_schema["properties"]["target"]["oneOf"],
                   &(&1["properties"]["kind"]["enum"] == ["opening"])
                 )

          refute Enum.any?(ir.tools, &(&1.name == "propose_structure"))

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "work-design-prepare",
                 name: "prepare_chapter_work",
                 arguments: %{
                   "target" => target,
                   "design" => design,
                   "used_materials" => []
                 }
               }
             ]
           }}

        2 ->
          assert %{"chapter_target" => %{"kind" => "opening"}} =
                   NovelApplication.SessionHistory.supplied_creation_target(ir, ir)

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "work-design-deliver",
                 name: "propose_prose",
                 arguments: %{
                   "mode" => "create",
                   "purpose" => "deliver",
                   "request_confirmation" => false,
                   "target" => target,
                   "body" => body,
                   "working_design_ref" => "observation:work-design-prepare",
                   "used_materials" => []
                 }
               }
             ]
           }}

        3 ->
          {:ok, %{content: "章稿已交付。", tool_calls: []}}
      end
    end)

    {:ok, turn} = run_turn(%{work_id: work.id, text: "写第一章，一章一起写完。"})

    assert [pending] =
             Enum.filter(
               NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries,
               & &1["pending"]
             )

    assert pending["artifact_type"] == "prose_fragment"
    assert pending["payload"]["working_design"]["design"] == design
    assert pending["payload"]["working_design"]["ref"] == "observation:work-design-prepare"
    assert pending["payload"]["body"] == body
    assert ReadingProjectionService.chapter_directory(work.id) == []

    original = pending
    original_ref = "artifact:" <> original["artifact_id"]

    Stub.set_handler(fn ir ->
      last = List.last(NovelCommon.RequestIR.Observation.current_turn_observations(ir))
      spec = Enum.find(ir.tools, &(&1.name == "propose_prose"))

      case last && last.call_id do
        nil ->
          refute spec && "retitle_candidate" in spec.input_schema["properties"]["mode"]["enum"]

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "retitle-read",
                 name: "read_delivery",
                 arguments: %{"artifact_ref" => original_ref}
               }
             ]
           }}

        "retitle-read" ->
          assert last.content["editable_chapter_title"] == "夜路"
          assert "retitle_candidate" in spec.input_schema["properties"]["mode"]["enum"]

          {:ok,
           %{
             content: "",
             tool_calls: [
               %{
                 id: "retitle-draft",
                 name: "propose_prose",
                 arguments: %{
                   "mode" => "retitle_candidate",
                   "purpose" => "deliver",
                   "request_confirmation" => false,
                   "candidate_ref" => original_ref,
                   "candidate_base_hash" => last.content["base_hash"],
                   "chapter_title" => "留给她拆",
                   "used_materials" => []
                 }
               }
             ]
           }}

        "retitle-draft" ->
          assert last.status == "ok", inspect(last.content)
          {:ok, %{content: "已只改章名。", tool_calls: []}}
      end
    end)

    {:ok, _} =
      run_turn(%{work_id: work.id, session_id: turn.session_id, text: "这章改叫《留给她拆》，正文别动。"})

    deliveries = NovelPersistence.AdoptionRepository.delivery_history(work.id).deliveries
    pending = Enum.find(deliveries, &(&1["payload"]["chapter_title"] == "留给她拆"))
    assert pending["pending"]
    assert pending["payload"]["revision_of"]["artifact_ref"] == original_ref
    assert pending["draft_origin"] == original_ref
    assert pending["draft_number"] == 2
    assert pending["revision_source"]["artifact_ref"] == original_ref
    assert pending["payload"]["body"] == body
    assert pending["payload"]["working_design"] == original["payload"]["working_design"]
    assert pending["payload"]["material_basis"] == original["payload"]["material_basis"]
    assert pending["payload"]["chapter_id"] == original["payload"]["chapter_id"]
    assert pending["payload"]["target_path"] == original["payload"]["target_path"]

    assert {:ok, historic} =
             NovelPersistence.AdoptionRepository.delivery_original(
               work.id,
               original["artifact_id"]
             )

    assert historic["payload"]["chapter_title"] == "夜路"
    assert historic["payload"]["body"] == body
    assert ReadingProjectionService.chapter_directory(work.id) == []

    action = Enum.find(pending["eligible_effects"], &(&1["action_type"] == "accept"))
    edited = String.replace(body, "北门", "南门")

    approve =
      NovelPersistence.DataCase.delivery_decision_fixture(
        work.id,
        turn.session_id,
        action,
        edited
      )

    assert {:ok, %{"action_status" => "adopted", "effect" => effect}} = approve.()
    chapter_id = effect["chapter_id"]
    assert {:ok, chapter} = ReadingProjectionService.chapter_content(chapter_id, work.id)
    assert chapter.content == edited
    assert chapter.title == "留给她拆"
    refute chapter.design_presence.has_chapter_plan
    refute chapter.design_presence.has_scene_plans

    %{observation: current} =
      NovelApplication.AgentTools.execute(
        "read_chapter",
        %{"chapter_id" => chapter_id},
        "read-current-chapter",
        %{work_id: work.id}
      )

    assert current.status == "ok"
    assert Enum.map_join(current.content["segments"], "", & &1["text"]) == edited
    refute Map.has_key?(current.content, "working_design")

    %{observation: observation} =
      NovelApplication.AgentTools.execute(
        "read_chapter",
        %{"chapter_id" => chapter_id, "working_design_only" => true},
        "read-historical-design",
        %{work_id: work.id}
      )

    assert observation.status == "ok"

    assert observation.source_refs == []
    assert observation.content["material_kind"] == "historical_working_design"

    assert observation.content["working_design"]["artifact_ref"] ==
             "artifact:" <> pending["artifact_id"]

    assert observation.content["working_design"]["design"]["design"] == design
    refute Map.has_key?(observation.content, "base_hash")
  end

  defp first_prose_call(work_id, call, title, body) do
    %{
      id: call,
      name: "propose_prose",
      arguments: NovelPersistence.DataCase.initial_prose_args(work_id, title, body)
    }
  end

  defp run_turn(params) do
    assert {:ok, started} = AuthoringAgent.start_turn(params)
    turn_id = started.turn_id

    assert_receive {:turn_result, %{"turn_id" => ^turn_id, "status" => status} = result}
                   when status != "running",
                   5_000

    {:ok, Map.put(started, :turn_result, result)}
  end
end

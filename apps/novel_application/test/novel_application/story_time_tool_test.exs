defmodule NovelApplication.StoryTimeToolTest do
  use ExUnit.Case, async: true

  alias NovelApplication.{AgentTools, CreativeMaterialBasis, SessionHistory, StoryTimeTool}
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.{MessageCoverage, Observation, Projection}

  @run %{
    work_id: "work",
    session_id: "session",
    run_id: "run",
    parent_turn_ref: "turn"
  }

  defp read(tool, call, source, version, content, status \\ "ok") do
    {
      tool,
      %{},
      %{
        call_id: call,
        status: status,
        source_refs: [%{ref: source}],
        versions: Observation.version_binding(call, version),
        content:
          Map.merge(
            %{"tool" => tool, "summary" => "实际原文", "base_hash" => "base-" <> version},
            content
          )
      }
    }
  end

  defp sources do
    a =
      read(
        "read_chapter",
        "first",
        "chapter:one",
        "v1",
        %{
          "chapter_id" => "one",
          "reachable" => true,
          "segments" => [
            %{"kind" => "text", "ref" => "t1", "text" => "初九卖秤。"},
            %{"kind" => "line_break", "ref" => "b1", "text" => "\r\n"},
            %{"kind" => "text", "ref" => "t2", "text" => "三天后开布包。"},
            %{"kind" => "text", "ref" => nil, "text" => "未完整供应"}
          ]
        },
        "partial"
      )

    b =
      read("read_delivery", "second", "artifact:two", "v2", %{
        "artifact_ref" => "artifact:two",
        "material_kind" => "pending_prose",
        "segments" => [%{"kind" => "text", "ref" => "t1", "text" => "又过两周，拟将布包送出。"}]
      })

    [a, b]
  end

  defp request(reads, tail \\ []) do
    messages =
      [
        RequestIR.message(:application_base, :application, [RequestIR.text_block("当前作品")]),
        RequestIR.message(:user, :author, [RequestIR.text_block("核对时间关系")], %{
          source_refs: [%{ref: "author_input:turn"}]
        })
      ] ++
        Enum.flat_map(reads, fn {tool, args, observation} ->
          call = observation.call_id

          schema =
            Enum.find(AgentTools.specs(), &(&1.name == tool))
            |> Map.get(:schema_version, "tools/v1")

          [
            RequestIR.message(:assistant, :model, [
              RequestIR.tool_call_block(tool, args, call, schema)
            ]),
            RequestIR.message(:tool, :tool_result, [
              RequestIR.Observation.block(call, observation)
            ])
          ]
        end) ++ tail

    messages =
      messages
      |> MessageCoverage.annotate(@run)
      |> Enum.with_index(1)
      |> Enum.map(fn {message, sequence} ->
        update_in(
          message.canonical_ref,
          &Map.merge(&1, %{sequence: sequence, run_status: "running"})
        )
      end)

    source = SessionHistory.build_request_ir(@run, messages, AgentTools.specs())

    assert {:ok, actual} = RequestIR.Transcript.select_supply(source)
    {source, actual}
  end

  defp evidence(call, ref),
    do: %{"observation_ref" => "observation:" <> call, "segment_refs" => [ref]}

  defp args do
    a = evidence("first", "t1")
    b = evidence("first", "t2")
    c = evidence("second", "t1")

    %{
      "events" => [
        %{"id" => "sale", "description" => "卖秤", "assertion" => "reported", "evidence" => [a]},
        %{"id" => "open", "description" => "打开布包", "assertion" => "reported", "evidence" => [b]},
        %{"id" => "send", "description" => "拟送出", "assertion" => "planned", "evidence" => [c]}
      ],
      "relations" => [
        %{
          "from" => "sale",
          "to" => "open",
          "kind" => "elapsed",
          "minimum" => 3,
          "maximum" => 3,
          "unit" => "day",
          "evidence" => [a, b]
        },
        %{
          "from" => "open",
          "to" => "send",
          "kind" => "elapsed",
          "minimum" => 2,
          "maximum" => 2,
          "unit" => "week",
          "evidence" => [b, c]
        }
      ],
      "query" => %{"from" => "sale", "to" => "send"},
      "days_per_week" => 7
    }
  end

  defp resolve("work", {:chapter, "one"}), do: {:ok, "v1"}
  defp resolve("work", {:prose_candidate, "artifact:two"}), do: {:ok, "v2"}
  defp resolve(_, _), do: {:error, :unavailable}

  defp analyze(input, request, resolver \\ &resolve/2),
    do:
      StoryTimeTool.analyze(
        input,
        "analysis",
        %{work_id: "work", actual_request: request},
        resolver
      )

  test "conditional calculation binds only actual supplied prose and preserves candidate/plan authority distinction" do
    {_, actual} = request(sources())
    assert {:ok, observation} = analyze(args(), actual)
    assert observation.source_refs == []
    assert observation.status == "ok"
    assert observation.content["material_kind"] == "conditional_time_analysis"
    assert observation.content["days_per_week_assumption"] == 7

    assert observation.content["result"] == %{
             "status" => "exact",
             "relation" => "before",
             "unit" => "day",
             "minimum" => %{"days" => 17, "inclusive" => true, "constraint_refs" => ["r1", "r2"]},
             "maximum" => %{"days" => 17, "inclusive" => true, "constraint_refs" => ["r1", "r2"]},
             "conflicts" => []
           }

    assert observation.content["source_dependencies"] == ["artifact:two", "chapter:one"]
    [first, _, last] = observation.content["events"]
    assert first["assertion"] == "reported"
    assert last["assertion"] == "planned"

    assert hd(first["evidence"]) == %{
             "observation_ref" => "observation:first",
             "source_ref" => "chapter:one",
             "source_kind" => "formal_prose",
             "source_version" => "v1",
             "base_hash" => "base-v1",
             "segment_refs" => ["t1"]
           }

    assert hd(last["evidence"])["source_kind"] == "pending_prose"
    assert hd(last["evidence"])["base_hash"] == "base-v2"
    block = RequestIR.Observation.block("analysis", observation)
    assert {:story_time, deps} = NovelApplication.MaterialSource.key(block)
    assert {:ok, version} = StoryTimeTool.source_version("work", deps, &resolve/2)
    assert Observation.source_version(block) == version

    {_, supplied} = request(sources() ++ [{"analyze_story_time", args(), observation}])

    assert {:error, _} =
             CreativeMaterialBasis.bind("work", supplied, [
               %{"observation_ref" => "observation:analysis", "source_ref" => "chapter:one"}
             ])

    for target <- ~w(chat_completions anthropic_messages responses_api) do
      assert {:ok, wire} = Projection.project(supplied, target)
      encoded = Jason.encode!(wire)
      assert encoded =~ "conditional_time_analysis"
      assert encoded =~ "analyze_story_time"
      assert encoded =~ "pending_prose"
    end
  end

  test "rejects an unselected request, absent evidence, incomplete range, separator, self-reported version and foreign scope" do
    {source, actual} = request(sources())
    assert {:error, :story_time_source_required} = analyze(args(), source)

    assert {:error, :story_time_source_required} =
             StoryTimeTool.analyze(
               args(),
               "other",
               %{work_id: "other", actual_request: actual},
               &resolve/2
             )

    for bad <- [
          evidence("absent", "t1"),
          evidence("first", "t99"),
          evidence("first", "b1"),
          %{"observation_ref" => "observation:first", "segment_refs" => [nil]},
          Map.put(evidence("first", "t1"), "source_version", "v1")
        ] do
      input = put_in(args(), ["events", Access.at(0), "evidence"], [bad])
      assert {:error, :story_time_source_required} = analyze(input, actual)
    end

    assert %{
             artifact: nil,
             question: nil,
             observation: %{
               status: "unavailable",
               content: %{"error_code" => "story_time_source_required"}
             }
           } =
             AgentTools.execute("analyze_story_time", args(), "missing", %{work_id: "work"})

    {_, without_candidate} = request(Enum.take(sources(), 1))
    assert {:error, :story_time_source_required} = analyze(args(), without_candidate)
  end

  test "any changed or unavailable dependency invalidates the interpretation; no current version is guessed" do
    {_, actual} = request(sources())
    {:ok, observation} = analyze(args(), actual)
    deps = observation.content["source_dependencies"]

    original_version =
      Observation.source_version(RequestIR.Observation.block("analysis", observation))

    for key <- [{:chapter, "one"}, {:prose_candidate, "artifact:two"}] do
      changed = fn work, source ->
        if source == key, do: {:ok, "new"}, else: resolve(work, source)
      end

      missing = fn work, source ->
        if source == key, do: {:error, :unavailable}, else: resolve(work, source)
      end

      assert {:error, :story_time_source_stale} = analyze(args(), actual, changed)
      assert {:error, :story_time_source_stale} = analyze(args(), actual, missing)
      assert {:ok, version} = StoryTimeTool.source_version("work", deps, changed)
      refute version == original_version

      assert {:error, :story_time_source_stale} =
               StoryTimeTool.source_version("work", deps, missing)
    end
  end

  test "conflicting assumptions are a real analytical result, not a fabricated source or admission error" do
    {_, actual} = request(sources())

    extra = %{
      "from" => "send",
      "to" => "sale",
      "kind" => "before",
      "evidence" => [evidence("first", "t1"), evidence("second", "t1")]
    }

    input = Map.update!(args(), "relations", &(&1 ++ [extra]))
    assert {:ok, observation} = analyze(input, actual)

    assert observation.content["result"] == %{
             "status" => "conflicting_assumptions",
             "constraint_refs" => ["r1", "r2", "r3"],
             "conflicts" => [
               %{"event_ids" => ["open", "sale", "send"], "constraint_refs" => ["r1", "r2", "r3"]}
             ]
           }

    assert Enum.map(observation.content["relations"], & &1["constraint_ref"]) == [
             "r1",
             "r2",
             "r3"
           ]

    assert observation.source_refs == []
  end

  test "complete conditional results retain independent conflicts without replacing the normal conclusion" do
    {_, actual} = request(sources())
    proof = [evidence("first", "t1"), evidence("second", "t1")]

    input =
      args()
      |> Map.update!(
        "events",
        &(&1 ++
            [
              %{
                "id" => "d",
                "description" => "另一事件",
                "assertion" => "reported",
                "evidence" => proof
              },
              %{
                "id" => "e",
                "description" => "另一事件的先后疑问",
                "assertion" => "hypothesis",
                "evidence" => proof
              }
            ])
      )
      |> Map.update!(
        "relations",
        &(&1 ++
            [
              %{"from" => "d", "to" => "e", "kind" => "before", "evidence" => proof},
              %{"from" => "e", "to" => "d", "kind" => "before", "evidence" => proof}
            ])
      )

    assert {:ok, observation} = analyze(input, actual)

    assert %{
             "status" => "exact",
             "minimum" => %{"days" => 17},
             "maximum" => %{"days" => 17},
             "conflicts" => [%{"event_ids" => ["d", "e"], "constraint_refs" => ["r3", "r4"]}]
           } =
             observation.content["result"]

    assert observation.content["source_dependencies"] == ["artifact:two", "chapter:one"]
    assert observation.source_refs == []
  end

  test "real evidence and long duration fit by complete material bytes, not old per-field counts" do
    refs = Enum.map(1..17, &"t#{&1}")

    reads =
      for i <- 1..5 do
        read("read_chapter", "read#{i}", "chapter:one", "v1", %{
          "chapter_id" => "one",
          "reachable" => true,
          "segments" => Enum.map(refs, &%{"kind" => "text", "ref" => &1, "text" => "原文。"})
        })
      end

    {_, actual} = request(reads)

    proof =
      for i <- 1..5 do
        %{
          "observation_ref" => "observation:read#{i}",
          "segment_refs" => if(i == 1, do: refs, else: ["t1"])
        }
      end

    long_id = String.duplicate("时", 40)
    description = String.duplicate("源", 420)
    ids = [long_id | Enum.map(1..39, &Integer.to_string/1)]

    input = %{
      "events" =>
        Enum.map(ids, fn id ->
          %{
            "id" => id,
            "description" => if(id == long_id, do: description, else: "事件"),
            "assertion" => "reported",
            "evidence" => if(id == long_id, do: proof, else: [evidence("read1", "t1")])
          }
        end),
      "relations" => [
        %{
          "from" => long_id,
          "to" => "39",
          "kind" => "elapsed",
          "minimum" => 1_000_001,
          "maximum" => 1_000_001,
          "unit" => "week",
          "evidence" => [evidence("read1", "t1")]
        }
      ],
      "query" => %{"from" => long_id, "to" => "39"},
      "days_per_week" => 400
    }

    assert {:ok, observation} = analyze(input, actual)

    assert %{
             "status" => "exact",
             "minimum" => %{"days" => 400_000_400},
             "maximum" => %{"days" => 400_000_400},
             "conflicts" => []
           } = observation.content["result"]

    assert length(observation.content["events"]) == 40
    [first | _] = observation.content["events"]
    assert first["id"] == long_id
    assert first["description"] == description
    assert length(first["evidence"]) == 5
    assert hd(first["evidence"])["segment_refs"] == refs
  end

  test "complete material supply budget rejects oversized inputs or evidence-enriched results before source lookup" do
    {_, actual} = request(sources())
    no_lookup = fn _, _ -> flunk("oversized material must not trigger current source reads") end

    too_long =
      put_in(args(), ["events", Access.at(0), "description"], String.duplicate("字", 7000))

    assert {:error, :story_time_analysis_too_large} = analyze(too_long, actual, no_lookup)

    ids = Enum.map(1..90, &Integer.to_string/1)

    many = %{
      "events" =>
        Enum.map(
          ids,
          &%{
            "id" => &1,
            "description" => "事件",
            "assertion" => "reported",
            "evidence" => [evidence("first", "t1")]
          }
        ),
      "relations" => [],
      "query" => %{"from" => "1", "to" => "90"}
    }

    assert NovelApplication.MaterialPage.fits?(many)
    assert {:error, :story_time_analysis_too_large} = analyze(many, actual, no_lookup)
  end

  test "actual request preparation withdraws a derived time result when either source changes or disappears" do
    # Tool supply now checks actual delivery identity; synthetic source refs are not real delivery options.
    :ok = Ecto.Adapters.SQL.Sandbox.checkout(NovelPersistence.Repo)
    {_, selected} = request(sources())
    {:ok, observation} = analyze(args(), selected)
    {source, _} = request(sources() ++ [{"analyze_story_time", args(), observation}])

    for {key, source_call, change, expected} <- [
          {{:chapter, "one"}, "first", {:ok, "new-v1"}, "stale"},
          {{:prose_candidate, "artifact:two"}, "second", {:ok, "new-v2"}, "stale"},
          {{:prose_candidate, "artifact:two"}, "second", {:error, :unavailable}, "unavailable"}
        ] do
      base_resolve = fn work, target ->
        if target == key, do: change, else: resolve(work, target)
      end

      resolver = fn
        work, {:story_time, dependencies} ->
          StoryTimeTool.source_version(work, dependencies, base_resolve)

        work, target ->
          base_resolve.(work, target)
      end

      parent = self()

      commit = fn sequence, message ->
        send(parent, {:commit, sequence, message})
        {:ok, 1}
      end

      basis = fn work, _ ->
        {:ok,
         NovelPersistence.CreativeMaterialRepo.formal_context_basis(%{
           positions: %{volumes: []},
           profile: %{id: work, title: "测试作品"},
           characters: [],
           rules: [],
           foreshadowing: [],
           outline: %{main_outline: %{}, volumes: [], chapters: []}
         })}
      end

      assert {:ok, actual, _} =
               SessionHistory.prepare_execution(
                 source,
                 commit,
                 resolver,
                 fn _, _, _, _ -> {:ok, []} end,
                 basis
               )

      assert_receive {:commit, _, qualifier}

      assert hd(qualifier.blocks).content["coverage"] == %{
               ("observation:" <> source_call) => %{"status" => expected},
               "observation:analysis" => %{"status" => expected}
             }

      assert_receive {:commit, _, _basis}

      observations = Map.new(Observation.visible_observations(actual), &{&1.call_id, &1})
      assert observations["analysis"].status == expected
      assert observations["analysis"].content["material_kind"] == "historical_reference"
      refute Map.has_key?(observations["analysis"].content, "result")
      refute Map.has_key?(observations["analysis"].content, "relations")
      unaffected = if source_call == "first", do: "second", else: "first"
      assert observations[unaffected].status in ["ok", "partial"]

      for target <- ~w(chat_completions anthropic_messages responses_api) do
        assert {:ok, wire} = Projection.project(actual, target)
        encoded = Jason.encode!(wire)
        refute encoded =~ "conditional_time_analysis"
        assert encoded =~ "historical_reference"
      end

      assert {:ok, original} = RequestIR.Transcript.select_supply(source)

      historical =
        Enum.find(Observation.visible_observations(original), &(&1.call_id == "analysis"))

      assert historical.content == observation.content
    end
  end

  test "a revoked source observation cannot be used even when the resolver would return its old version" do
    revocation =
      RequestIR.message(
        :scope_update,
        :application,
        [
          RequestIR.Scope.block(%{
            "work_id" => "work",
            "coverage" => %{"observation:first" => %{"status" => "stale"}}
          })
        ],
        %{versions: %{"change_reason" => "observation_qualification_changed"}}
      )

    {_, actual} = request(sources(), [revocation])
    assert {:error, :story_time_source_required} = analyze(args(), actual)
  end
end

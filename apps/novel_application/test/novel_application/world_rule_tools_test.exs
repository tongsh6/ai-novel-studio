defmodule NovelApplication.WorldRuleToolsTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.{AgentTools, WorkService}
  alias NovelCommon.RequestIR
  alias NovelPersistence.{Repo, WorkArchiveRepo}
  import NovelPersistence.DataCase, only: [adopt_fixture: 2]

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(pid) end)
    {:ok, work} = WorkService.create(%{title: "世界规则测试", genre: "悬疑"})
    %{work: work}
  end

  defp add_rule(work, title, content, tags \\ []) do
    assert {:ok, %{"memory_id" => id}} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => "world_rule",
                 "title" => title,
                 "content" => content,
                 "tags" => tags,
                 "material_basis" => []
               }
             })

    id
  end

  defp request(work, reads \\ []) do
    run = %{
      work_id: work.id,
      session_id: "session-rules",
      run_id: "run-rules",
      parent_turn_ref: "parent",
      goal: %{"source_ref" => "author_input:parent", "version" => 1}
    }

    messages =
      [
        RequestIR.message(:user, :author, [RequestIR.text_block("查世界规则")], %{
          source_refs: [%{ref: "author_input:parent"}]
        })
      ] ++
        Enum.flat_map(reads, fn {args, obs} ->
          name = obs.content["tool"]

          [
            RequestIR.message(:assistant, :model, [
              RequestIR.tool_call_block(name, args, obs.call_id, name <> "/v1")
            ]),
            RequestIR.message(:tool, :tool_result, [RequestIR.Observation.block(obs.call_id, obs)])
          ]
        end)

    source =
      RequestIR.new(%{
        context_scope: :session,
        run: run,
        system: RequestIR.system_envelope("创作"),
        messages: RequestIR.MessageCoverage.annotate(messages, run),
        tools: AgentTools.specs()
      })

    assert {:ok, selected} = RequestIR.Transcript.select_supply(source)

    tools =
      Enum.flat_map(selected.tools, fn
        %{name: "read_world_rules"} ->
          [NovelApplication.WorldRuleRead.spec(selected)]

        %{name: name} = spec
        when name in ["propose_new_world_rule", "propose_world_rule_replacement"] ->
          NovelApplication.WorldRuleProposal.supply(spec, selected)

        spec ->
          [spec]
      end)

    tools = NovelApplication.CreativeMaterialBasis.offer_materials(tools, selected, nil)
    %{selected | tools: tools}
  end

  defp context(work, request) do
    %{
      work_id: work.id,
      session_id: "session-rules",
      turn_id: "turn-rules",
      actual_request: request
    }
  end

  defp tool(request, name), do: Enum.find(request.tools, &(&1.name == name))

  test "09G 只查已确认世界规则，支持浏览、按词和定点，未供应的引用不可选", %{work: work} do
    first = add_rule(work, "东渡口夜禁", "东渡口二更至天亮不得载客。", ["东渡口", "夜禁"])
    add_rule(work, "西门钟楼", "城门落锁后，钟会倒着走。", ["钟楼"])

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => "style_rule",
                 "title" => "写法",
                 "content" => "不用旁白解释。",
                 "material_basis" => []
               }
             })

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => "foreshadowing",
                 "title" => "伏笔",
                 "content" => "井底有字。",
                 "material_basis" => []
               }
             })

    req = request(work)

    browse =
      AgentTools.execute("read_world_rules", %{}, "browse", context(work, req))

    assert browse.observation.status == "ok"
    facts = browse.observation.content["facts"]
    assert length(facts) == 2
    assert Enum.all?(facts, &(&1["data"]["type"] == "WORLD_RULE"))

    ref = "memory:" <> first

    assert Enum.any?(
             facts,
             &(&1["ref"] == ref and &1["data"]["content"] == "东渡口二更至天亮不得载客。" and
                 &1["data"]["tags"] == ["东渡口", "夜禁"])
           )

    refute Enum.any?(facts, &(&1["data"]["content"] == "不用旁白解释。"))
    refute Enum.any?(facts, &(&1["data"]["content"] == "井底有字。"))

    hit =
      AgentTools.execute("read_world_rules", %{"query" => "钟楼"}, "query", context(work, req))

    assert [%{"data" => %{"summary" => "西门钟楼"}}] = hit.observation.content["facts"]

    miss =
      AgentTools.execute("read_world_rules", %{"query" => "不存在"}, "miss", context(work, req))

    assert miss.observation.content["facts"] == []
    assert miss.observation.content["summary"] =~ "没找到"

    next_req = request(work, [{%{}, browse.observation}])

    pointed =
      AgentTools.execute(
        "read_world_rules",
        %{"target_ref" => ref},
        "target",
        context(work, next_req)
      )

    assert [%{"ref" => ^ref}] = pointed.observation.content["facts"]

    unknown =
      AgentTools.execute(
        "read_world_rules",
        %{"target_ref" => "memory:00000000-0000-0000-0000-000000000000"},
        "unknown",
        context(work, next_req)
      )

    assert unknown.observation.content["error_code"] == "invalid_world_rule_target"

    mixed =
      AgentTools.execute(
        "read_world_rules",
        %{"query" => "钟", "target_ref" => ref},
        "mixed",
        context(work, next_req)
      )

    assert mixed.observation.content["error_code"] == "invalid_world_rule_read"
  end

  test "09G 分页续读按同版继续，并可经取材核对进入新规则稿", %{work: work} do
    for index <- 1..12 do
      add_rule(work, "规则#{index}", String.duplicate("夜", 800) <> "#{index}")
    end

    req = request(work)
    first = AgentTools.execute("read_world_rules", %{}, "page-1", context(work, req))
    assert first.observation.status == "partial"
    assert is_binary(first.observation.content["next_cursor"])
    assert length(first.observation.content["facts"]) < 12

    collect = fn collect, obs, seen ->
      if cursor = obs.content["next_cursor"] do
        req = request(work, [{%{}, obs}])

        continuing =
          AgentTools.execute(
            "read_world_rules",
            %{"cursor" => cursor},
            "next",
            context(work, req)
          )

        assert continuing.observation.status in ["partial", "ok"]
        refs = Enum.map(obs.content["facts"], & &1["ref"])
        collect.(collect, continuing.observation, seen ++ refs)
      else
        seen ++ Enum.map(obs.content["facts"], & &1["ref"])
      end
    end

    all = collect.(collect, first.observation, [])

    assert length(all) == 12
    assert length(Enum.uniq(all)) == 12

    stale =
      AgentTools.execute(
        "read_world_rules",
        %{"cursor" => "world-rule-page:missing"},
        "stale",
        context(work, req)
      )

    assert stale.observation.content["error_code"] == "invalid_world_rule_cursor"

    second_req = request(work, [{%{}, first.observation}])
    rule_spec = tool(second_req, "propose_new_world_rule")
    [key | _] = rule_spec.input_schema["properties"]["used_materials"]["items"]["enum"]

    delivered =
      AgentTools.execute(
        "propose_new_world_rule",
        %{
          "title" => "新规则",
          "content" => "新月之夜不点灯。",
          "used_materials" => [key],
          "request_confirmation" => false
        },
        "new-rule",
        context(work, second_req)
      )

    assert delivered.artifact["artifact_type"] == "world_setting"
    assert delivered.artifact["payload"]["category"] == "world_rule"

    assert [%{"kind" => "rules", "ref" => "memory:" <> _, "version" => _}] =
             delivered.artifact["payload"]["material_basis"]

    assert delivered.question == nil
  end

  test "11B 只在本次读全且仍有效时列出原条，同文拒绝，目标失效后不再供给", %{work: work} do
    original = "东渡口二更至天亮不得载客。"
    id = add_rule(work, "东渡口夜禁", original, ["夜禁"])
    ref = "memory:" <> id

    req = request(work)
    refute tool(req, "propose_world_rule_replacement")

    no_read =
      AgentTools.execute(
        "propose_world_rule_replacement",
        %{
          "replacement" => ref,
          "content" => "东渡口三更至天亮不得载客。",
          "used_materials" => [],
          "request_confirmation" => false
        },
        "no-read",
        context(work, req)
      )

    assert no_read.observation.content["error_code"] == "setting_revision_source_required"

    read =
      AgentTools.execute("read_world_rules", %{}, "read", context(work, req))

    next_req = request(work, [{%{}, read.observation}])
    spec = tool(next_req, "propose_world_rule_replacement")
    assert spec.input_schema["properties"]["replacement"]["enum"] == [ref]

    same =
      AgentTools.execute(
        "propose_world_rule_replacement",
        %{
          "replacement" => ref,
          "content" => original,
          "used_materials" => [],
          "request_confirmation" => false
        },
        "same",
        context(work, next_req)
      )

    assert same.observation.content["error_code"] == "setting_revision_unchanged"

    unknown =
      AgentTools.execute(
        "propose_world_rule_replacement",
        %{
          "replacement" => "memory:00000000-0000-0000-0000-000000000000",
          "content" => "别的内容。",
          "used_materials" => [],
          "request_confirmation" => false
        },
        "unknown",
        context(work, next_req)
      )

    assert unknown.observation.content["error_code"] == "setting_revision_source_required"

    [rule] = WorkArchiveRepo.world_rules(work.id)

    basis = %{
      "kind" => "rules",
      "ref" => ref,
      "version" => NovelPersistence.CreativeMaterialRepo.version("memory", rule)
    }

    assert {:ok, _} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => "world_rule",
                 "title" => rule.summary,
                 "content" => "东渡口三更至天亮不得载客。",
                 "tags" => rule.tags,
                 "material_basis" => [],
                 "replacement" => %{
                   "basis" => basis,
                   "before" => original,
                   "version" => rule.version
                 }
               }
             })

    stale_req = request(work, [{%{}, read.observation}])
    refute tool(stale_req, "propose_world_rule_replacement")

    after_change =
      AgentTools.execute("read_world_rules", %{}, "after", context(work, stale_req))

    assert [%{"data" => %{"content" => "东渡口三更至天亮不得载客。"}}] =
             after_change.observation.content["facts"]
  end

  test "11A 拒绝空标题和重复标签", %{work: work} do
    req = request(work)

    for args <- [
          %{
            "title" => "  ",
            "content" => "内容。",
            "used_materials" => [],
            "request_confirmation" => false
          },
          %{
            "tags" => ["甲", "甲"],
            "content" => "内容。",
            "used_materials" => [],
            "request_confirmation" => false
          }
        ] do
      result = AgentTools.execute("propose_new_world_rule", args, "bad", context(work, req))
      assert result.artifact == nil
      assert result.observation.content["error_code"] == "invalid_world_rule_proposal"
    end
  end
end

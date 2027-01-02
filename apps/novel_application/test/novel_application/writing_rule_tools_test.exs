defmodule NovelApplication.WritingRuleToolsTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelApplication.{AgentTools, WorkService}
  alias NovelCommon.RequestIR
  alias NovelPersistence.Repo
  import NovelPersistence.DataCase, only: [adopt_fixture: 2]

  setup do
    pid = Sandbox.start_owner!(Repo, shared: true)
    on_exit(fn -> Sandbox.stop_owner(pid) end)
    {:ok, work} = WorkService.create(%{title: "写作要求测试", genre: "悬疑"})
    %{work: work}
  end

  defp add_rule(work, category, title, content, tags \\ []) do
    assert {:ok, %{"memory_id" => id}} =
             adopt_fixture(work.id, %{
               artifact_type: "world_setting",
               payload: %{
                 "category" => category,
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
      session_id: "session-writing",
      run_id: "run-writing",
      parent_turn_ref: "parent",
      goal: %{"source_ref" => "author_input:parent", "version" => 1}
    }

    messages =
      [
        RequestIR.message(:user, :author, [RequestIR.text_block("查写作要求")], %{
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
        %{name: "read_writing_rules"} ->
          [NovelApplication.WritingRuleRead.spec(selected)]

        %{name: name} = spec
        when name in ["propose_style_rule", "propose_writing_constraint"] ->
          NovelApplication.WritingRuleProposal.supply(spec, selected)

        spec ->
          [spec]
      end)

    tools = NovelApplication.CreativeMaterialBasis.offer_materials(tools, selected, nil)
    %{selected | tools: tools}
  end

  defp context(work, request) do
    %{
      work_id: work.id,
      session_id: "session-writing",
      turn_id: "turn-writing",
      actual_request: request
    }
  end

  defp tool(request, name), do: Enum.find(request.tools, &(&1.name == name))

  test "09H 只查已确认风格规则与创作约束，支持类别、按词、组合、定点与空结果提示", %{
    work: work
  } do
    style = add_rule(work, "style_rule", "叙事约束", "不用旁白解释钟声。", ["旁白"])
    constraint = add_rule(work, "constraint", "不失忆解围", "不得靠失忆免除人物已经作出的承诺。")

    add_rule(work, "world_rule", "东渡口夜禁", "二更至天亮不得载客。")
    add_rule(work, "foreshadowing", "伏笔", "井底有字。")

    req = request(work)

    browse = AgentTools.execute("read_writing_rules", %{}, "browse", context(work, req))
    assert browse.observation.status == "ok"
    facts = browse.observation.content["facts"]
    assert length(facts) == 2

    assert Enum.sort(Enum.map(facts, & &1["data"]["type"])) == ["CONSTRAINT", "STYLE_RULE"]
    refute Enum.any?(facts, &(&1["data"]["content"] == "二更至天亮不得载客。"))
    refute Enum.any?(facts, &(&1["data"]["content"] == "井底有字。"))

    style_ref = "memory:" <> style
    constraint_ref = "memory:" <> constraint

    assert Enum.any?(
             facts,
             &(&1["ref"] == style_ref and &1["data"]["content"] == "不用旁白解释钟声。" and
                 &1["data"]["tags"] == ["旁白"])
           )

    only_style =
      AgentTools.execute(
        "read_writing_rules",
        %{"rule_type" => "STYLE_RULE"},
        "style",
        context(work, req)
      )

    assert [%{"ref" => ^style_ref}] = only_style.observation.content["facts"]

    only_constraint =
      AgentTools.execute(
        "read_writing_rules",
        %{"rule_type" => "CONSTRAINT"},
        "constraint",
        context(work, req)
      )

    assert [%{"ref" => ^constraint_ref}] = only_constraint.observation.content["facts"]

    by_style_word =
      AgentTools.execute("read_writing_rules", %{"query" => "旁白"}, "word", context(work, req))

    assert [%{"ref" => ^style_ref}] = by_style_word.observation.content["facts"]

    combo =
      AgentTools.execute(
        "read_writing_rules",
        %{"rule_type" => "CONSTRAINT", "query" => "旁白"},
        "combo",
        context(work, req)
      )

    assert combo.observation.content["facts"] == []
    assert combo.observation.content["summary"] =~ "没有相同字样"

    miss =
      AgentTools.execute("read_writing_rules", %{"query" => "不存在"}, "miss", context(work, req))

    assert miss.observation.content["facts"] == []
    assert miss.observation.content["summary"] =~ "没有相同字样"

    next_req = request(work, [{%{"rule_type" => "STYLE_RULE"}, only_style.observation}])

    pointed =
      AgentTools.execute(
        "read_writing_rules",
        %{"target_ref" => style_ref},
        "target",
        context(work, next_req)
      )

    assert [%{"ref" => ^style_ref}] = pointed.observation.content["facts"]

    unknown =
      AgentTools.execute(
        "read_writing_rules",
        %{"target_ref" => "memory:00000000-0000-0000-0000-000000000000"},
        "unknown",
        context(work, next_req)
      )

    assert unknown.observation.content["error_code"] == "invalid_writing_rule_target"

    mixed =
      AgentTools.execute(
        "read_writing_rules",
        %{"query" => "旁白", "target_ref" => style_ref},
        "mixed",
        context(work, next_req)
      )

    assert mixed.observation.content["error_code"] == "invalid_writing_rule_read"

    bad_type =
      AgentTools.execute(
        "read_writing_rules",
        %{"rule_type" => "WORLD_RULE"},
        "bad-type",
        context(work, req)
      )

    assert bad_type.observation.content["error_code"] == "invalid_writing_rule_read"

    {:ok, empty_work} = WorkService.create(%{title: "空规则作品", genre: "悬疑"})
    empty_req = request(empty_work)

    empty_both =
      AgentTools.execute("read_writing_rules", %{}, "empty", context(empty_work, empty_req))

    assert empty_both.observation.content["facts"] == []
    assert empty_both.observation.content["summary"] =~ "没有已确认的全书风格规则和创作约束"

    empty_style =
      AgentTools.execute(
        "read_writing_rules",
        %{"rule_type" => "STYLE_RULE"},
        "empty-style",
        context(empty_work, empty_req)
      )

    assert empty_style.observation.content["facts"] == []
    assert empty_style.observation.content["summary"] =~ "本次所查类别没有已确认条目"
  end

  test "09H 分页续读按同版继续，并可经取材进入新要求稿", %{work: work} do
    for index <- 1..12 do
      add_rule(work, "style_rule", "写法#{index}", String.duplicate("月", 800) <> "#{index}")
    end

    req = request(work)
    first = AgentTools.execute("read_writing_rules", %{}, "page-1", context(work, req))
    assert first.observation.status == "partial"
    assert is_binary(first.observation.content["next_cursor"])
    assert length(first.observation.content["facts"]) < 12

    collect = fn collect, obs, seen ->
      if cursor = obs.content["next_cursor"] do
        req = request(work, [{%{}, obs}])

        continuing =
          AgentTools.execute(
            "read_writing_rules",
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
        "read_writing_rules",
        %{"cursor" => "writing-rule-page:missing"},
        "stale",
        context(work, req)
      )

    assert stale.observation.content["error_code"] == "invalid_writing_rule_cursor"

    second_req = request(work, [{%{}, first.observation}])
    style_spec = tool(second_req, "propose_style_rule")
    [key | _] = style_spec.input_schema["properties"]["used_materials"]["items"]["enum"]

    delivered =
      AgentTools.execute(
        "propose_style_rule",
        %{
          "title" => "月夜节奏",
          "content" => "写月夜时不堆叠形容词，用动作和停顿交代情绪。",
          "used_materials" => [key],
          "request_confirmation" => false
        },
        "new-style",
        context(work, second_req)
      )

    assert delivered.artifact["artifact_type"] == "world_setting"
    assert delivered.artifact["payload"]["category"] == "style_rule"

    assert [%{"kind" => "rules", "ref" => "memory:" <> _, "version" => _}] =
             delivered.artifact["payload"]["material_basis"]

    assert delivered.question == nil
  end

  test "11C、11D 按工具固定类别交付并拒绝替换字段与无效标题标签", %{work: work} do
    req = request(work)

    style =
      AgentTools.execute(
        "propose_style_rule",
        %{
          "title" => "重逢留白",
          "content" => "写久别重逢，尽量用称呼和动作表现关系变化。",
          "used_materials" => [],
          "request_confirmation" => false
        },
        "style",
        context(work, req)
      )

    assert style.artifact["payload"]["category"] == "style_rule"
    assert style.artifact["payload"]["content"] == "写久别重逢，尽量用称呼和动作表现关系变化。"

    constraint =
      AgentTools.execute(
        "propose_writing_constraint",
        %{
          "content" => "不得靠突然失忆免除人物已经作出的承诺。",
          "used_materials" => [],
          "request_confirmation" => false
        },
        "constraint",
        context(work, req)
      )

    assert constraint.artifact["payload"]["category"] == "constraint"

    replacement = %{
      "content" => "不得靠失忆免除承诺。",
      "replacement" => "memory:00000000-0000-0000-0000-000000000000",
      "used_materials" => [],
      "request_confirmation" => false
    }

    rejected =
      AgentTools.execute("propose_style_rule", replacement, "replace", context(work, req))

    assert rejected.artifact == nil
    assert rejected.observation.content["error_code"] == "invalid_writing_rule_proposal"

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
      result =
        AgentTools.execute("propose_writing_constraint", args, "bad", context(work, req))

      assert result.artifact == nil
      assert result.observation.content["error_code"] == "invalid_writing_rule_proposal"
    end
  end
end

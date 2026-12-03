defmodule NovelApplication.AgenticPlanDraftPlannerTest do
  use ExUnit.Case, async: true
  alias NovelAgent.Provider.Execution
  alias NovelApplication.{AgentPlanToolContract, AuthoringTranscript, JudgmentProtocol}
  alias NovelApplication.TestAgenticLoopFixtures, as: Fixtures
  alias NovelCommon.RequestIR

  @author "  先继续写《开端》，把工作量和计划告诉我。\r\n"
  @target "chapter:77777777-7777-4777-8777-777777777777"

  for operation <- [:draft, :revision] do
    test "#{operation} 计划步骤携带原始章身份、篇幅、权限和作者说明；当前 run 的目标与预算可验证" do
      operation = unquote(operation)
      step = prose_step() |> Map.merge(%{"target_word_count" => 900, "risk_hint" => "high"})
      result = response(operation, [step], "  先查资料，不改已有正文。\n")
      input = plan_input(operation)
      assert {:ok, judgment} = invoke(input, [result])
      assert %{plan: plan, meta: meta} = judgment.plan_result
      assert meta.summary == "  先查资料，不改已有正文。\n"

      assert meta.author_narrative_source.provider_call_ref ==
               result.provider_output.provider_call_ref

      assert plan.run_ref == input.options[:plan_run].run_id
      assert plan.goal_version == input.options[:plan_run].goal.version
      assert plan.version == unquote(if(operation == :revision, do: 2, else: 1))
      assert [saved] = plan.steps
      assert saved.target_chapter_ref == @target
      assert saved.target_chapter == "第01章：开端"
      assert saved.requested_chapter_raw == "第01章"
      assert saved.authoring_intent == :continuation
      assert saved.target_word_count == 900
      assert saved.risk_hint == :high
      assert saved.write_intent == :tentative

      assert {:ok, restored} =
               NovelDomain.AgentPlan.new(RequestIR.json_value(Map.from_struct(plan)))

      assert restored.steps == plan.steps
      assert judgment.provider_call_count == 1
      assert {:ok, ir} = AuthoringTranscript.to_request_ir(judgment.transcript)
      assert {:ok, []} = RequestIR.pending_call_ids(ir)
      assert [%{status: "passed"}] = receipts(ir)
    end
  end

  test "作者明确选章时，计划不能换章或扩大真实运行授权" do
    input = plan_input(:draft)
    original = input.options[:plan_run]

    run = %{
      original
      | trigger: %{kind: "user_message"},
        goal: Map.put(original.goal, :source_ref, original.parent_turn_ref),
        authority_scope: %{
          production_write: false,
          draft_chapter_ref: @target,
          allowed_tools: ["prose_writing"]
        }
    }

    wrong =
      Map.put(prose_step(), "target_chapter_ref", "chapter:88888888-8888-4888-8888-888888888888")

    refute wrong["target_chapter_ref"] == @target

    assert {:error, :author_draft_target_mismatch} =
             NovelApplication.AgenticPlanDraftPlanner.plan_from_result(
               run,
               response(:draft, [wrong])
             )

    assert {:ok, bound, _} =
             NovelApplication.AgenticPlanDraftPlanner.plan_from_result(
               run,
               response(:draft, [Map.delete(prose_step(), "target_chapter_ref")])
             )

    assert [%{target_chapter_ref: @target}] = bound.steps

    world =
      Fixtures.plan_step("world", "world_building", "世界设定",
        kind: "act",
        write_intent: "tentative"
      )
      |> Map.put("artifact_type", "world_setting")

    assert {:error, {:plan_step_target_not_allowed, ["world_building"]}} =
             NovelApplication.AgenticPlanDraftPlanner.plan_from_result(
               run,
               response(:draft, [world]),
               proposal: {run.profile_ref, ["world_building"]}
             )
  end

  test "计划请求不预装全章索引；修订当前合法载荷仍与作者原文和实际工具分开" do
    initial = plan_input(:draft)
    revision = plan_input(:revision)
    first = JudgmentProtocol.request_for_production(initial)
    second = JudgmentProtocol.request_for_production(revision)
    assert first.system == second.system

    for {ir, expected, closed} <- [
          {first, "agent_plan_draft", "agent_plan_revision"},
          {second, "agent_plan_revision", "agent_plan_draft"}
        ] do
      names = Enum.map(ir.tools, & &1.name)
      assert expected in names
      refute closed in names
      assert RequestIR.Tools.tool_choice(ir) == "auto"
      assert NovelTest.TestProviderPrompt.author_text(ir) == @author
      scope = NovelTest.TestProviderPrompt.scope_content(ir)
      refute Map.has_key?(scope["facts"], "chapters")
      refute Map.has_key?(scope["operation"], "chapter_index")

      assert Enum.any?(
               ir.messages,
               &(&1.role == "user" and &1.source_refs == [%{ref: "author-turn"}])
             )

      for wire <- ~w(chat_completions responses_api anthropic_messages) do
        assert {:ok, body} = RequestIR.Projection.project(ir, wire)
        assert Jason.encode!(body) =~ expected
      end
    end

    assert get_in(NovelTest.TestProviderPrompt.scope_content(first), ["operation", "current_plan"]) ==
             nil

    assert get_in(NovelTest.TestProviderPrompt.scope_content(second), [
             "operation",
             "current_plan",
             "plan_version"
           ]) == 1
  end

  test "计划不能授予未知能力、错作品章引用或跨能力参数；在同一真实历史纠正后才接收" do
    bad_steps = [
      Map.put(prose_step(), "target_tool_ref", "unknown_capability"),
      Map.put(prose_step(), "target_word_count", "800"),
      Map.put(prose_step(), "target_chapter_ref", "chapter:not-a-uuid"),
      Map.put(prose_step(), "authoring_intent", "接着写些新内容"),
      Map.put(prose_step(), "target_tool_ref", "world_building"),
      Map.put(prose_step(), "artifact_type", "world_rule_seed")
    ]

    for bad <- bad_steps do
      result = response(:draft, [prose_step()])
      assert {:ok, judgment} = invoke(plan_input(:draft), [response(:draft, [bad]), result])
      assert judgment.provider_call_count == 2
      assert {:ok, ir} = AuthoringTranscript.to_request_ir(judgment.transcript)

      assert [%{status: "failed", call_id: rejected}, %{status: "passed", call_id: passed}] =
               receipts(ir)

      refute rejected == passed

      assert judgment.plan_result.meta.author_narrative_source.provider_call_ref ==
               result.provider_output.provider_call_ref

      assert {:ok, []} = RequestIR.pending_call_ids(ir)
    end
  end

  test "计划步骤的具体拒收字段进入下一次主 Agent 请求，同一调用回执可追溯" do
    parent = self()
    invalid = Map.put(prose_step(), "kind", "bad_kind")

    {:ok, answers} =
      Agent.start_link(fn -> [response(:draft, [invalid]), response(:draft, [prose_step()])] end)

    exec = %Execution{
      result_fn: fn ir ->
        send(parent, {:actual_plan_request, ir})
        Agent.get_and_update(answers, fn [answer | rest] -> {{:ok, answer}, rest} end)
      end
    }

    assert {:ok, judgment} = JudgmentProtocol.request_judgment(exec, %{}, plan_input(:draft))
    assert_receive {:actual_plan_request, first}
    assert_receive {:actual_plan_request, correction}
    assert first.system == correction.system
    assert Enum.take(correction.messages, length(first.messages)) == first.messages
    assert [failure] = receipts(correction)
    assert failure.status == "failed"
    assert failure.detail["message"] =~ "plan.steps[0].kind"
    assert failure.detail["message"] =~ "explore"
    assert judgment.provider_call_count == 2
  end

  test "主 Agent 的可选计划意图缺省保留安全追加依据；显式非法值两次均拒" do
    omitted = Map.delete(prose_step(), "authoring_intent")

    assert {:ok, %{plan_result: %{plan: plan, meta: meta}} = judgment} =
             invoke(plan_input(:draft), [response(:draft, [omitted])])

    assert hd(plan.steps).authoring_intent == nil
    assert meta.authoring_intent_default == "safe_append_inline"
    assert judgment.provider_call_count == 1
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(judgment.transcript)
    assert [%{detail: %{"authoring_intent_default" => "safe_append_inline"}}] = receipts(ir)
    invalid = Map.put(omitted, "authoring_intent", "随便写")

    assert {:error, _, state} =
             invoke(plan_input(:draft), [response(:draft, [invalid]), response(:draft, [invalid])])

    assert state.provider_call_count == 2
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.judgment_transcript)
    assert ["failed", "failed"] == Enum.map(receipts(ir), & &1.status)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  test "模型省略/设置计划篇幅、目标及世界产物类型均保持绑定" do
    for {step, intent, count} <- [
          {prose_step(), :continuation, nil},
          {Map.put(prose_step(), "authoring_intent", "rewrite"), :rewrite, nil},
          {Map.put(prose_step(), "target_word_count", 30_000), :continuation, 20_000},
          {Map.put(prose_step(), "authoring_intent", nil), nil, nil}
        ] do
      assert {:ok, judgment} = invoke(plan_input(:draft), [response(:draft, [step])])
      [actual] = judgment.plan_result.plan.steps
      assert actual.authoring_intent == intent
      assert actual.target_word_count == count
    end

    world =
      Fixtures.plan_step("world", "world_building", "补充世界规则",
        kind: "act",
        write_intent: "tentative"
      )
      |> Map.put("artifact_type", "world_rule_seed")

    assert {:ok, judgment} = invoke(plan_input(:draft), [response(:draft, [world])])
    assert [%{artifact_type: "world_rule_seed"}] = judgment.plan_result.plan.steps
  end

  test "模型自填的嵌套信封或二次编码不能替代计划对象" do
    for invalid <- [
          %{"plan" => Jason.encode!(%{"steps" => [prose_step()]})},
          %{
            "name" => "agent_plan_draft",
            "arguments" => %{"plan" => %{"steps" => [prose_step()]}}
          }
        ] do
      args =
        %{
          "plan" => %{},
          "author_reasoning" => "先核情况。",
          "reason_codes" => ["plan"],
          "confidence" => 1.0
        }
        |> Map.merge(invalid)

      assert {:error, _, state} =
               invoke(plan_input(:draft), [
                 answer("agent_plan_draft", args),
                 answer("agent_plan_draft", args)
               ])

      assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.judgment_transcript)
      assert length(receipts(ir)) == 2
      assert Enum.all?(receipts(ir), &(&1.status == "failed"))
    end
  end

  defp plan_input(operation) do
    base = Fixtures.judgment_input()
    run = base.options[:plan_run]

    run = %{
      run
      | authority_scope: %{
          production_write: false,
          allowed_tools: ["prose_writing", "world_building"]
        }
    }

    Fixtures.main_plan_input(%{base | author_text: @author, options: [plan_run: run]}, operation)
  end

  defp prose_step do
    Fixtures.plan_step("write", "prose_writing", "先查资料后续写",
      kind: "act",
      write_intent: "tentative",
      authoring_intent: "continuation",
      target_chapter_ref: @target,
      target_chapter: "第01章：开端",
      requested_chapter_raw: "第01章"
    )
  end

  defp response(operation, steps, text \\ "保留已有材料。") do
    tool = if operation == :draft, do: "agent_plan_draft", else: "agent_plan_revision"
    %{tool_calls: [call]} = Fixtures.plan_tool_call_result(text, steps, tool_name: tool)
    answer(tool, call["arguments"])
  end

  defp answer(tool, args) do
    id = Fixtures.unique_provider_call_id("pc-plan")
    Fixtures.judgment_response("", [%{name: tool, id: "tool-" <> id, arguments: args}], id)
  end

  defp invoke(input, answers) do
    {:ok, counter} = Agent.start_link(fn -> answers end)

    execution = %Execution{
      result_fn: fn _ ->
        Agent.get_and_update(counter, fn [first | rest] -> {{:ok, first}, rest} end)
      end
    }

    JudgmentProtocol.request_judgment(execution, %{}, input)
  end

  defp receipts(ir),
    do: for(m <- ir.messages, b <- m.blocks, b.type == "validation_result", do: b)

  test "AgentPlanToolContract.validation_errors 精确指出缺失必填与非法枚举值" do
    assert AgentPlanToolContract.validation_errors(
             hd(response(:draft, [prose_step()]).tool_calls).arguments
           ) == []

    errors =
      AgentPlanToolContract.validation_errors(%{
        "author_reasoning" => "x",
        "plan" => %{
          "steps" => [
            %{
              "step_id" => "s1",
              "kind" => "write",
              "description" => "d",
              "success_criteria" => []
            }
          ]
        },
        "reason_codes" => [],
        "confidence" => 1.5
      })

    assert Enum.any?(errors, &(&1 =~ "plan.steps[0] 缺少必填字段 target_tool_ref"))
    assert Enum.any?(errors, &(&1 =~ "plan.steps[0].kind 只能是 explore｜act"))
    assert Enum.any?(errors, &(&1 =~ "arguments.confidence 不能大于 1"))
  end
end

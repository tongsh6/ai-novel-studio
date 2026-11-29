defmodule NovelApplication.JudgmentPlanProtocolTest do
  @moduledoc """
  判断入口的单计划接收协议：作者正文、闭合回执与当前 Scope 读取资格。
  只观察真实请求与响应；计划被接收不等于获准执行或采纳。
  """
  use ExUnit.Case, async: true

  alias NovelAgent.Provider.Execution

  alias NovelApplication.{
    AgentNarrativeSource,
    AuthoringTranscript,
    JudgmentProtocol,
    JudgmentToolContract
  }

  alias NovelCommon.Contracts.ProviderOutput
  alias NovelCommon.RequestIR
  alias NovelDomain.AgentRun

  defp response(text, calls, ref \\ "call-1") do
    %{
      content: text,
      tool_calls: calls,
      provider_output: %ProviderOutput{
        provider_run_ref: "run-#{ref}",
        provider_call_ref: ref,
        status: :ok,
        content: %{text: text, tool_calls: calls}
      }
    }
  end

  defp call(name, args), do: %{id: "tool-#{name}", name: name, arguments: args}

  defp input(opts \\ []) do
    {:ok, run} =
      AgentRun.new(%{
        run_id: "run-judgment-fixture",
        work_id: "work-judgment-fixture",
        workspace_id: "workspace-judgment-fixture",
        session_id: "session-judgment-fixture",
        parent_turn_ref: "author-turn",
        origin_frame_ref: "frame-judgment-fixture",
        profile_ref: "judgment_plan_v1",
        goal: %{text: "根据本章实际内容判断", version: 1},
        authority_scope: %{production_write: false, allowed_tools: ["prose_writing"]}
      })

    %{
      author_text: "根据本章实际内容判断",
      scope: %{
        work_id: run.work_id,
        facts: %{
          work: %{ref: "work:#{run.work_id}", work_id: run.work_id, title: "协议测试作品"}
        },
        context: %{},
        coverage: %{}
      },
      source_input_ref: "author-turn",
      supplied_context_refs: ["work:#{run.work_id}"],
      options: Keyword.put_new(opts, :plan_run, run)
    }
  end

  defp plan_args do
    %{
      "plan" => %{
        "steps" => [
          %{
            "step_id" => "s1",
            "kind" => "act",
            "description" => "写正文",
            "success_criteria" => ["done"],
            "target_tool_ref" => "prose_writing",
            "authoring_intent" => nil
          }
        ]
      },
      "author_reasoning" => "先取证再写",
      "reason_codes" => ["planned"],
      "confidence" => 0.9
    }
  end

  defp plan_decision_call do
    call("judgment_decision", %{
      "action" => "plan",
      "dialogue_goal" => "分步执行",
      "author_reasoning" => "需要计划"
    })
  end

  defp plan_pair do
    [call("agent_plan_draft", plan_args()), plan_decision_call()]
  end

  defp execution(results) do
    parent = self()
    ref = make_ref()
    Process.put(ref, results)

    %Execution{
      result_fn: fn prompt ->
        send(parent, {:provider_request, prompt})
        [result | rest] = Process.get(ref)
        Process.put(ref, if(rest == [], do: [result], else: rest))

        case result do
          {:error, _} = error -> error
          _ -> {:ok, result}
        end
      end
    }
  end

  defp blocks(%{messages: messages}, type) do
    for message <- messages,
        block <- message.blocks,
        Map.get(block, :type) == type,
        do: block
  end

  defp validation_blocks(transcript), do: blocks(transcript, "validation_result")

  test "正文 direct 与计划共享字段合同，拒绝缺失、跨能力和非法引用" do
    alias NovelApplication.{AgentPlanToolContract, JudgmentDecisionToolContract}
    fields = AgentPlanToolContract.prose_parameter_properties()
    execute = JudgmentDecisionToolContract.schema_for_action("execute").properties
    step = AgentPlanToolContract.schema().properties.plan.properties.steps.items.properties

    assert Map.take(execute, Map.keys(fields)) == fields
    assert Map.take(step, Map.keys(fields)) == fields

    assert {:error, :missing_authoring_intent} =
             JudgmentDecisionToolContract.validate_execute_target_fields(%{
               capability: "prose_writing"
             })

    assert :ok =
             JudgmentDecisionToolContract.validate_execute_target_fields(%{
               capability: "prose_writing",
               authoring_intent: nil
             })

    assert {:error, {:prose_parameter_field_conflict, %{fields: [:target_chapter_ref]}}} =
             JudgmentDecisionToolContract.validate_execute_target_fields(%{
               capability: "plot_outline",
               target_chapter_ref: nil
             })

    assert {:error, :invalid_target_chapter_ref} =
             AgentPlanToolContract.validate_prose_parameters("prose_writing", %{
               authoring_intent: "continuation",
               target_chapter_ref: "chapter:invalid"
             })

    assert {:error, :invalid_prose_parameters} =
             AgentPlanToolContract.validate_prose_parameters("prose_writing", %{
               authoring_intent: "continuation",
               target_word_count: 0
             })
  end

  test "当前 direct 判断的真实通过回执绑定动态计划，拒绝重新选择目标或字数" do
    alias NovelApplication.AgenticPlanDraftPlanner
    alias NovelApplication.AgentPlanSourceBinding

    ref = "chapter:11111111-1111-4111-8111-111111111111"

    parameters = %{
      "authoring_intent" => "continuation",
      "target_chapter" => "海港",
      "target_chapter_ref" => ref,
      "requested_chapter_raw" => "第二章",
      "target_word_count" => 900
    }

    source = input(capabilities: ["prose_writing"])
    run = source.options[:plan_run]

    args =
      Map.merge(parameters, %{
        "action" => "execute",
        "capability" => "prose_writing",
        "dialogue_goal" => "续写第二章约900字"
      })

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([response("续写第二章。", [call("judgment_decision", args)], "direct-jp03")]),
               %{},
               source
             )

    assert_receive {:provider_request, _}

    routed = %{
      run
      | profile_ref: "prose_drafting_with_quality_v1",
        authority_scope:
          Map.put(run.authority_scope, :profile_selection, %{
            source: "judgment_loop",
            profile_ref: "prose_drafting_with_quality_v1"
          })
    }

    snapshot = %{stage_state: %{judgment_transcript: judgment.transcript}}

    assert [receipt] = validation_blocks(judgment.transcript)
    assert receipt.status == "passed"
    assert receipt.detail["direct_prose_source_input_ref"] == run.parent_turn_ref
    assert receipt.detail["direct_prose_goal_version"] == run.goal.version

    assert %{
             call_ref: call_ref,
             parameters: %{
               target_chapter_ref: ^ref,
               authoring_intent: "continuation",
               target_word_count: 900
             }
           } =
             AgentPlanSourceBinding.direct_prose_binding(routed, snapshot)

    assert call_ref == receipt.call_id

    refute AgentPlanSourceBinding.direct_prose_binding(
             %{routed | run_id: "foreign-run"},
             snapshot
           )

    refute AgentPlanSourceBinding.direct_prose_binding(
             %{routed | parent_turn_ref: "different-input"},
             snapshot
           )

    refute AgentPlanSourceBinding.direct_prose_binding(
             %{routed | goal: %{routed.goal | version: 2}},
             snapshot
           )

    assert {:error, :direct_prose_binding_required, %{provider_call_count: 0}} =
             AgenticPlanDraftPlanner.draft_plan_with_meta(routed, %Execution{
               result_fn: fn _ -> flunk("缺真实判断回执不得调用模型") end
             })

    [step] = plan_args()["plan"]["steps"]
    good_step = Map.merge(step, parameters)
    bad_step = Map.put(good_step, "target_word_count", 300)
    good = put_in(plan_args(), ["plan", "steps"], [good_step])
    bad = put_in(plan_args(), ["plan", "steps"], [bad_step])

    assert {:ok, plan, meta} =
             AgenticPlanDraftPlanner.draft_plan_with_meta(
               routed,
               execution([
                 response(
                   "",
                   [Map.put(call("agent_plan_draft", bad), :id, "bad-plan")],
                   "bad-plan"
                 ),
                 response(
                   "",
                   [Map.put(call("agent_plan_draft", good), :id, "good-plan")],
                   "good-plan"
                 )
               ]),
               snapshot
             )

    assert meta.provider_call_count == 2

    assert [%{target_chapter_ref: ^ref, authoring_intent: :continuation, target_word_count: 900}] =
             plan.steps

    assert_receive {:provider_request, first}

    binding =
      NovelTest.TestProviderPrompt.scope_content(first)["operation"]["direct_prose_binding"]

    assert binding["call_ref"] == call_ref
    assert binding["parameters"]["target_word_count"] == 900
    assert_receive {:provider_request, corrected}

    assert Enum.any?(
             validation_blocks(corrected),
             &(&1.status == "failed" and inspect(&1.detail) =~ "direct_prose_parameters_changed")
           )

    # 原计划修订输入必须提供相同的完整结构字段，而不是仅标题/摘要。
    revised_run = %{routed | plan: plan, plan_ref: plan.plan_id, plan_version: plan.version}

    assert {:ok, _, _} =
             AgenticPlanDraftPlanner.revise_plan_with_meta(
               revised_run,
               execution([
                 response(
                   "",
                   [Map.put(call("agent_plan_revision", good), :id, "revision-plan")],
                   "revision-plan"
                 )
               ]),
               snapshot
             )

    assert_receive {:provider_request, revision}
    current = NovelTest.TestProviderPrompt.scope_content(revision)["operation"]["current_plan"]

    assert [
             %{
               "target_chapter_ref" => ^ref,
               "target_word_count" => 900,
               "authoring_intent" => "continuation"
             }
           ] = current["steps"]
  end

  test "单个完整计划通过校验即闭合，但不授予执行或采纳权限" do
    result = response("", [call("agent_plan_draft", plan_args())])

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([result]), %{}, input())

    assert judgment.action == "plan"
    assert judgment.provider_call_count == 1
    assert judgment.narrative == "先取证再写"
    assert judgment.narrative_source.tool_call_narrative_field == "author_reasoning"

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(judgment.transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    assert {:ok, _prompt} = RequestIR.prepare_request(ir)
    assert JudgmentProtocol.complete_validation(judgment.transcript) == judgment.transcript

    assert [receipt] = validation_blocks(judgment.transcript)
    assert receipt.call_id == "tool-agent_plan_draft"
    assert receipt.reason_code == "agent_plan_validated"
    assert receipt.status == "passed"
    assert receipt.detail["execution_authorized"] == false
    assert receipt.detail["canon_written"] == false

    assert :ok =
             AgentNarrativeSource.verify(judgment.narrative, judgment.narrative_source, %{
               "run-call-1" => result.provider_output
             })
  end

  for {label, tools, total, open?, targets, reason_code} <- [
        {"探索已关闭", [], 2, false, ["chapter_read"], "exploration_not_available"},
        {"超过剩余读取额度", ["chapter_read", "archive_read"], 1, true, ["chapter_read", "archive_read"],
         "exploration_budget_exceeded"},
        {"请求未开放工具", ["archive_read"], 0, true, ["chapter_read"], "exploration_not_available"}
      ] do
    test "单个只读计划不能绕过当前 Scope：#{label}" do
      targets = unquote(Macro.escape(targets))

      steps =
        targets
        |> Enum.with_index(1)
        |> Enum.map(fn {target, index} ->
          %{
            "step_id" => "read-#{index}",
            "kind" => "explore",
            "description" => "核对已有作品材料。",
            "success_criteria" => ["source_checked"],
            "target_tool_ref" => target,
            "exploration_query" => if(target == "chapter_read", do: "第一章", else: "profile")
          }
        end)

      args = put_in(plan_args(), ["plan", "steps"], steps)
      bad = response("", [call("agent_plan_draft", args)], "read-plan")
      good = response("现有材料不足以核实整章；本轮先说明已知范围与尚未核实之处。", [], "bounded-reply")

      options = [
        explore: unquote(open?),
        explore_tools: unquote(Macro.escape(tools)),
        exploration_budget: %{
          total: unquote(total),
          open?: unquote(open?),
          remaining_tool_calls: if(unquote(open?), do: max(2 - unquote(total), 0), else: 0),
          continuation_open?: false,
          continuation: nil
        }
      ]

      assert :ok = JudgmentToolContract.validate(bad.tool_calls, :judgment)

      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(execution([bad, good]), %{}, input(options))

      assert judgment.action == "reply"
      assert judgment.provider_call_count == 2
      assert judgment.narrative == good.content

      assert [%{status: "failed", reason_code: reason_code}] =
               validation_blocks(judgment.transcript)

      assert reason_code == unquote(reason_code)
      assert {:ok, ir} = AuthoringTranscript.to_request_ir(judgment.transcript)
      assert {:ok, []} = RequestIR.pending_call_ids(ir)
    end
  end

  test "只读计划不能预支未来观察的续页，纠正后只接受当前真实下一页" do
    chapter_ref = "chapter:00000000-0000-0000-0000-000000000042"
    base_step = hd(plan_args()["plan"]["steps"]) |> Map.delete("authoring_intent")

    steps =
      for offset <- [6000, 12_000] do
        Map.merge(base_step, %{
          "step_id" => "page-#{offset}",
          "kind" => "explore",
          "description" => "继续核对章节正文。",
          "target_tool_ref" => "chapter_read",
          "exploration_query" => Jason.encode!(%{chapter_ref: chapter_ref, offset: offset})
        })
      end

    bad_args = put_in(plan_args(), ["plan", "steps"], steps)
    good_args = put_in(bad_args, ["plan", "steps"], [hd(steps)])

    options = [
      explore: true,
      explore_tools: ["chapter_read"],
      exploration_budget: %{
        total: 2,
        open?: true,
        remaining_tool_calls: 2,
        continuation_open?: true,
        continuation: %{tool: "chapter_read", chapter_ref: chapter_ref, next_offset: 6000}
      }
    ]

    # Scope declarations cannot by themselves grant a continuation. Supply a
    # canonical prior observation, with the exact page bounds, to this pure protocol fixture.
    assert {:error, {:judgment_protocol_violation, :exploration_continuation_mismatch}, _} =
             JudgmentProtocol.request_judgment(
               execution([response("", [call("agent_plan_draft", good_args)], "unbacked-page")]),
               %{},
               input(options)
             )

    protocol_input = input(options)
    {:ok, transcript} = JudgmentProtocol.transcript_for_production(protocol_input)

    prior = %{
      tool: "chapter_read",
      query: chapter_ref,
      refs: [chapter_ref],
      summary: "first supplied page",
      outcome: :partial,
      facts: %{},
      chapter_ref: chapter_ref,
      prose_total_chars: 18_000,
      prose_range: %{start: 1, end: 6000},
      next_offset: 6000
    }

    transcript =
      transcript
      |> AuthoringTranscript.append_assistant("", [
        RequestIR.tool_call_block(
          "judgment_decision",
          %{
            action: "explore",
            explore_request: %{tool: "chapter_read", query: chapter_ref}
          },
          "prior-page"
        )
      ])
      |> JudgmentProtocol.observation_transcript(%{tool_call_id: "prior-page"}, prior)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([
                 response("", [call("agent_plan_draft", bad_args)], "future-page"),
                 response("", [call("agent_plan_draft", good_args)], "observed-page")
               ]),
               %{},
               Map.put(protocol_input, :transcript, transcript)
             )

    assert judgment.provider_call_count == 2
    assert [accepted] = judgment.plan_result.plan.steps
    assert accepted.exploration_query == hd(steps)["exploration_query"]

    assert [
             %{status: "failed", reason_code: "exploration_continuation_mismatch"},
             %{status: "passed", reason_code: "agent_plan_validated"}
           ] = validation_blocks(judgment.transcript)

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(judgment.transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
  end

  test "已准备的上下文和阵容不占用只读计划的实际读取额度" do
    steps =
      for target <- ["context_assemble", "character_roster", "chapter_read", "archive_read"] do
        Map.merge(Map.delete(hd(plan_args()["plan"]["steps"]), "authoring_intent"), %{
          "step_id" => target,
          "kind" => "explore",
          "description" => "按已有材料核对当前范围。",
          "target_tool_ref" => target,
          "exploration_query" => if(target == "chapter_read", do: "第一章", else: "profile")
        })
      end

    args = put_in(plan_args(), ["plan", "steps"], steps)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([response("", [call("agent_plan_draft", args)])]),
               %{},
               input(
                 explore: true,
                 explore_tools: ["chapter_read", "archive_read"],
                 exploration_budget: %{total: 0, open?: true, remaining_tool_calls: 2}
               )
             )

    assert judgment.action == "plan"
    assert judgment.provider_call_count == 1
    assert length(judgment.plan_result.plan.steps) == 4

    assert [%{status: "passed", reason_code: "agent_plan_validated"}] =
             validation_blocks(judgment.transcript)
  end

  test "关闭探索后反复提交同一只读计划必须有界拒绝" do
    step =
      Map.merge(Map.delete(hd(plan_args()["plan"]["steps"]), "authoring_intent"), %{
        "kind" => "explore",
        "target_tool_ref" => "chapter_read",
        "exploration_query" => "第一章"
      })

    args = put_in(plan_args(), ["plan", "steps"], [step])
    result = response("", [call("agent_plan_draft", args)])

    assert {:error, {:judgment_protocol_violation, :exploration_not_available}, meta} =
             JudgmentProtocol.request_judgment(
               execution([result]),
               %{},
               input(
                 explore: false,
                 explore_tools: [],
                 exploration_budget: %{total: 2, open?: false, continuation_only?: false}
               )
             )

    assert meta.provider_call_count == 2
    receipts = validation_blocks(meta.judgment_transcript)
    assert length(receipts) == 2
    assert Enum.map(receipts, & &1.retryable) == [true, false]

    assert Enum.all?(
             receipts,
             &(&1.status == "failed" and &1.reason_code == "exploration_not_available")
           )

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(meta.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    for _ <- 1..2, do: assert_receive({:provider_request, _})
    refute_receive {:provider_request, _}, 20
  end

  test "判断计划契约只暴露一个完整计划工具，不再要求判断枚举或额外目标字段" do
    prompt = JudgmentProtocol.request_for_production(input())
    content = first_text(prompt)
    guidance = JudgmentToolContract.legal_combination_guidance()

    assert String.split(content, guidance) |> length() == 2
    refute content =~ "judgment_decision.plan"

    plan_tool = Enum.find(prompt.tools, &(&1.name == "agent_plan_draft"))
    assert plan_tool.input_schema == NovelApplication.AgentPlanToolContract.schema()
    refute Map.has_key?(plan_tool.input_schema.properties, :dialogue_goal)
    refute Map.has_key?(plan_tool.input_schema.properties, "dialogue_goal")
    assert JudgmentProtocol.actions() == ["execute", "explore"]
  end

  test "多个合法工具调用也必须纠错，单个计划可在同一请求历史修复" do
    first_call = call("agent_plan_draft", plan_args())
    second_call = %{first_call | id: "tool-second-plan"}
    bad = response("", [first_call, second_call])
    good = response("", [first_call], "corrected-plan")

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([bad, good]), %{}, input())

    assert judgment.action == "plan"
    assert judgment.provider_call_count == 2

    assert_receive {:provider_request, first}
    assert_receive {:provider_request, second}
    refute_receive {:provider_request, _}, 10

    assert message_text(hd(second.messages)) == message_text(hd(first.messages))
    assert second.tools == first.tools

    failed = validation_blocks(second)
    assert Enum.map(failed, & &1.call_id) == [first_call.id, second_call.id]

    assert Enum.all?(
             failed,
             &(&1.status == "failed" and &1.reason_code == "invalid_tool_combination")
           )

    correction = validation_text(List.last(second.messages))
    assert correction =~ JudgmentToolContract.legal_combination_guidance()
    assert correction =~ "保留同一作者输入、来源、目标、范围与权限"
  end

  test "计划的第二份正文重试后仍存在则拒绝，不选一份继续" do
    bad = response("先给计划。", [call("agent_plan_draft", plan_args())])
    still_bad = response("还是附带另一份说明。", [call("agent_plan_draft", plan_args())])

    assert {:error, {:judgment_protocol_violation, :author_narrative_content_conflict}, state} =
             JudgmentProtocol.request_judgment(execution([bad, still_bad]), %{}, input())

    assert state.provider_call_count == 2
    assert Enum.all?(validation_blocks(state.judgment_transcript), &(&1.status == "failed"))
    assert_receive {:provider_request, _}
    assert_receive {:provider_request, second}
    assert validation_text(List.last(second.messages)) =~ "content 必须为 null 或空字符串"
    refute_receive {:provider_request, _}, 10
  end

  test "单计划、普通回复和执行分别成立，旧计划枚举与双工具协议彻底拒绝" do
    assert {:ok, %{action: "plan", provider_call_count: 1}} =
             JudgmentProtocol.request_judgment(
               execution([response("", [call("agent_plan_draft", plan_args())])]),
               %{},
               input()
             )

    for calls <- [[plan_decision_call()], plan_pair()] do
      assert {:error, {:judgment_protocol_violation, :invalid_tool_arguments}, state} =
               JudgmentProtocol.request_judgment(execution([response("", calls)]), %{}, input())

      assert state.provider_call_count == 2
    end

    assert {:ok, %{action: "reply"}} =
             JudgmentProtocol.request_judgment(execution([response("普通答复", [])]), %{}, input())

    assert {:ok, %{action: "execute"}} =
             JudgmentProtocol.request_judgment(
               execution([
                 response("作者明确要求", [
                   call("judgment_decision", %{
                     "action" => "execute",
                     "capability" => "prose_writing",
                     "authoring_intent" => nil,
                     "dialogue_goal" => "写章"
                   })
                 ])
               ]),
               %{},
               input(capabilities: ["prose_writing"])
             )
  end

  defp message_text(%{blocks: _blocks} = message),
    do: NovelApplication.TestAgenticLoopFixtures.message_text(message)

  # 判断规则在 canonical system instructions，应用数据在 native Scope：
  # 文本断言必须读与 provider 同源的完整投影视图，而不是只看第一条消息。
  defp first_text(ir), do: NovelTest.TestProviderPrompt.text(ir)

  # 协议纠错事实既可能是 tool 原生 validation_result，也可能是无 pending call 时的
  # application_notice 文本消息；两种形态都从实际请求消息读取，不合成内容。
  defp validation_text(message) do
    validation =
      for block <- Map.get(message, :blocks, []),
          Map.get(block, :type) == "validation_result",
          into: "",
          do: Jason.encode!(block)

    message_text(message) <> validation
  end
end

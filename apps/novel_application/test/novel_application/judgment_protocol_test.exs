defmodule NovelApplication.JudgmentProtocolTest do
  use ExUnit.Case, async: true

  import NovelApplication.TestAgenticLoopFixtures,
    only: [
      judgment_response: 2,
      judgment_response: 3,
      judgment_call: 2,
      judgment_input: 0,
      judgment_input: 1,
      main_plan_input: 2
    ]

  import NovelApplication.TestAssertions,
    only: [assert_bound_narrative: 3, assert_bound_narrative: 4]

  alias NovelAgent.Provider.Execution
  alias NovelCommon.RequestIR
  alias NovelCommon.RequestIR.Projection
  alias NovelDomain.AgentRun

  alias NovelApplication.{
    AgentNarrativeSource,
    AuthorContentRegistration,
    AuthoringCheckpoint,
    AuthoringTaskPolicy,
    AuthoringTranscript,
    JudgmentProtocol,
    JudgmentToolContract
  }

  defp plan_decision_call do
    judgment_call("judgment_decision", %{
      "action" => "plan",
      "dialogue_goal" => "分步执行",
      "author_reasoning" => "需要计划"
    })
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

  defp assistant_messages(%{messages: messages}),
    do: Enum.filter(messages, &(Map.get(&1, :role) == "assistant"))

  defp blocks(%{messages: messages}, type) do
    for message <- messages,
        block <- message.blocks,
        Map.get(block, :type) == type,
        do: block
  end

  defp tool_call_blocks(transcript), do: blocks(transcript, "tool_call")
  defp validation_blocks(transcript), do: blocks(transcript, "validation_result")

  defp response_with_execution_refs(%{content: text, tool_calls: calls}, call_ref),
    do: response_with_execution_refs(text, calls, call_ref, "run-#{call_ref}")

  defp response_with_execution_refs(text, calls, call_ref, run_ref) do
    judgment_response(text, calls, call_ref)
    |> Map.put(:provider_call_ref, call_ref)
    |> Map.put(:provider_run_ref, run_ref)
  end

  test "非法多调用纠错逐一关闭本次调用，不遗留 pending 或覆盖历史结果" do
    bad =
      judgment_response("错误组合", [plan_decision_call(), judgment_call("unknown_operation", %{})])

    good = judgment_response("只讨论创作目标。", [])

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([bad, good]), %{}, judgment_input())

    assert judgment.narrative == "只讨论创作目标。"
    assert {:ok, ir} = AuthoringTranscript.to_request_ir(judgment.transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)

    validations =
      for message <- ir.messages,
          block <- message.blocks,
          block.type == "validation_result",
          do: block

    assert length(validations) == 2
    assert Enum.all?(validations, &(&1.status == "failed"))
  end

  test "独立原生读取组一次接收，保留逐项真实调用身份与参数" do
    calls =
      for {id, query} <- [{"read-profile", "profile"}, {"read-rules", "rules"}] do
        %{
          id: id,
          name: "judgment_decision",
          arguments: %{action: "explore", explore_request: %{tool: "archive_read", query: query}}
        }
      end

    input = judgment_input(explore: true, explore_tools: ["archive_read"])

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("", calls, "group-proposal")]),
               %{},
               input
             )

    assert judgment.action == "explore"
    assert judgment.provider_call_count == 1

    assert judgment.explore_requests == [
             %{tool_call_id: "read-profile", tool: "archive_read", query: "profile"},
             %{tool_call_id: "read-rules", tool: "archive_read", query: "rules"}
           ]

    assert Map.take(judgment, [:dialogue_goal, :narrative, :narrative_source, :reply_record]) ==
             %{}

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(judgment.transcript)
    assert {:ok, ["read-profile", "read-rules"]} = RequestIR.pending_call_ids(ir)
    assert_receive {:provider_request, _}
    refute_receive {:provider_request, _}, 10
  end

  test "读取组的任一成员无资格或响应来源不一致时整组失败闭合" do
    read = fn id, tool, query ->
      %{
        id: id,
        name: "judgment_decision",
        arguments: %{action: "explore", explore_request: %{tool: tool, query: query}}
      }
    end

    profile = read.("read-profile", "archive_read", "profile")
    rules = read.("read-rules", "archive_read", "rules")
    invalid_tool = read.("read-unavailable", "chapter_read", "第一章")
    future_page = read.("read-future", "archive_read", ~s({"facet":"rules","offset":100}))

    execute = %{
      id: "write-proposal",
      name: "judgment_decision",
      arguments: %{action: "execute", capability: "plot_outline", dialogue_goal: "改大纲"}
    }

    input =
      judgment_input(
        explore: true,
        explore_tools: ["archive_read"],
        capabilities: ["plot_outline"]
      )

    limited =
      put_in(input, [:options, :exploration_budget], %{open?: true, remaining_tool_calls: 1})

    actual = judgment_response("", [profile, rules], "original-group")

    for {bad, opts, reason} <- [
          {judgment_response("", [profile, invalid_tool]), input, "exploration_not_available"},
          {judgment_response("", [profile, future_page]), input,
           "exploration_continuation_mismatch"},
          {judgment_response("", [profile, rules]), limited, "exploration_budget_exceeded"},
          {judgment_response("", [profile, execute]), input, "invalid_tool_combination"},
          {judgment_response("附加说明", [profile, rules]), input,
           "author_narrative_content_conflict"},
          {%{actual | tool_calls: [rules, profile]}, input,
           "tool_call_not_bound_to_provider_output"},
          {%{actual | tool_calls: [profile]}, input, "tool_call_not_bound_to_provider_output"}
        ] do
      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(
                 execution([bad, judgment_response("仅说明现有资料。", [], "corrected-group")]),
                 %{},
                 opts
               )

      assert judgment.action == "reply"
      assert judgment.provider_call_count == 2
      assert_receive {:provider_request, _}
      assert_receive {:provider_request, corrected}
      assert {:ok, []} = RequestIR.pending_call_ids(corrected)
      failures = validation_blocks(corrected)
      assert length(failures) == length(bad.tool_calls)
      assert Enum.all?(failures, &(&1.status == "failed" and &1.reason_code == reason))
      assert blocks(corrected, "observation") == []
    end
  end

  test "立项修订工具显式 field/value 提案进入 judgment.profile_revision" do
    revision_call =
      judgment_call("propose_work_profile_revision", %{
        "title" => "主线目标",
        "body" => "让沈砚从被动卷入转向主动查账。",
        "field" => "main_goal",
        "value" => "在巡检收网前拿到暗抽主账。"
      })

    result = judgment_response("  作者要求把主线目标定得更主动。\n", [revision_call])

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([result]), %{}, judgment_input())

    assert judgment.action == "work_profile_revision"
    assert judgment.frame_type == "execution_candidate"
    assert judgment.profile_revision.field == "main_goal"
    assert judgment.profile_revision.value == "在巡检收网前拿到暗抽主账。"
    assert judgment.profile_revision.title == "主线目标"
    refute Map.has_key?(judgment.profile_revision, :author_reasoning)
    assert judgment.narrative == "  作者要求把主线目标定得更主动。\n"
    assert_bound_narrative(judgment.narrative_source, judgment.narrative, result.provider_output)
  end

  test "立项修订工具拒绝未知字段/数值字段非正整数" do
    bad_field =
      judgment_call("propose_work_profile_revision", %{
        "title" => "任意字段",
        "body" => "值",
        "field" => "not_a_field",
        "value" => "x"
      })

    assert {:error, _, _state} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("r", [bad_field])]),
               %{},
               judgment_input()
             )

    bad_numeric =
      judgment_call("propose_work_profile_revision", %{
        "title" => "目标体量",
        "body" => "约 30 万字",
        "field" => "target_length",
        "value" => "30万"
      })

    assert {:error, _, _state} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("r", [bad_numeric])]),
               %{},
               judgment_input()
             )
  end

  test "普通文本完整保留，一次 auto；未提供模型判断保持未知" do
    text = "  Strata 的工作过程缺少具体细节。\n\n可以继续讨论结尾。\n"
    result = judgment_response(text, [])

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([result]), %{}, judgment_input())

    assert judgment.action == "reply"
    assert judgment.provider_call_count == 1
    assert judgment.narrative == text
    assert judgment.candidate_directions == []
    assert judgment.model_interpretation_status == "not_provided"
    assert judgment.reply_record.model_interpretation == nil
    assert judgment.reply_record.supplied_context_refs == ["work:work-judgment-fixture"]

    assert judgment.reply_record.author_narrative_source == judgment.narrative_source

    assert_bound_narrative(judgment.narrative_source, text, result.provider_output)

    assert_receive {:provider_request, %{projection: %{tool_choice: "auto"}}}
    refute_receive {:provider_request, _}, 10
  end

  test "作者主动讨论 ref 和基线时原话正常交付，不因普通词面拒绝" do
    text = "  ref 用来定位对象；当前基线还需要同一作品的实际内容和有效版本。\r\n"
    result = judgment_response(text, [], "technical-reply")
    request = Map.put(judgment_input(), :author_text, "解释 ref 与当前基线之间有什么区别，只讨论机制。")

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([result]), %{}, request)

    assert judgment.action == "reply"
    assert judgment.provider_call_count == 1
    assert judgment.narrative == text

    assert_bound_narrative(judgment.narrative_source, text, result.provider_output)
  end

  test "提问以question唯一交付，原字节与选项均绑定实际Provider字段" do
    for options <- [
          [],
          [%{"value" => "one", "label" => " 第一章 "}],
          [
            %{
              "value" => "character:e9fe5f90-c939-4f9e-abee-da235d1eaa45",
              "label" => " 老沈\n（调查员） "
            }
          ]
        ] do
      question = "  要采用哪种结尾？\n"

      result =
        judgment_response("", [
          judgment_call("ask_author", %{"question" => question, "options" => options})
        ])

      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(execution([result]), %{}, judgment_input())

      assert judgment.action == "await_author"
      assert judgment.question == question
      assert judgment.options == options
      assert judgment.narrative_source.source_type == "provider_output_tool_narrative"
      assert judgment.narrative_source.tool_call_narrative_field == "question"
      assert judgment.narrative == question

      assert judgment.reply_record.author_narrative_source == judgment.narrative_source

      assert_bound_narrative(
        judgment.narrative_source,
        question,
        result.provider_output,
        %{tool_call_name: "ask_author", tool_call_narrative_field: "question"}
      )
    end
  end

  test "ask_author 只以question交付，另一份非空content即使相同也需纠错" do
    for content <- ["还有另一段说明。", "要采用哪种结尾？"] do
      result =
        judgment_response(content, [
          judgment_call("ask_author", %{question: "要采用哪种结尾？", options: []})
        ])

      assert {:error, {:judgment_protocol_violation, :author_question_content_conflict}, state} =
               JudgmentProtocol.request_judgment(execution([result]), %{}, judgment_input())

      assert state.provider_call_count == 2
    end
  end

  test "ask_author 选项与原调用不同则沿原 call 回执纠错，最多两次" do
    args = %{
      "question" => "  要修订哪位角色？\n",
      "options" => [%{"value" => "role-one", "label" => " 老沈\n（调查员） "}]
    }

    original = judgment_response("", [judgment_call("ask_author", args)])
    changed_args = put_in(args, ["options", Access.at(0), "label"], "老沈\n（调查员）")
    result = %{original | tool_calls: [judgment_call("ask_author", changed_args)]}

    assert {:error, {:judgment_protocol_violation, :tool_call_not_bound_to_provider_output},
            state} =
             JudgmentProtocol.request_judgment(execution([result]), %{}, judgment_input())

    assert state.provider_call_count == 2
    assert_receive {:provider_request, _}
    assert_receive {:provider_request, corrected}

    assert Enum.any?(List.last(corrected.messages).blocks, fn block ->
             block.type == "validation_result" and block.status == "failed" and
               block.call_id == "tool-ask_author" and
               block.reason_code == "tool_call_not_bound_to_provider_output"
           end)
  end

  test "ask_author 保留真实缺 id 来源及重复原 id 的 canonical 映射，不改变原字段值" do
    args = %{
      "question" => "  要修订哪位角色？\n",
      "options" => [%{"value" => "role-one", "label" => " 老沈\n（调查员） "}]
    }

    without_id = judgment_call("ask_author", args) |> Map.delete(:id)
    source_without_id = judgment_response("", [without_id], "missing-id")

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([source_without_id]),
               %{},
               judgment_input()
             )

    assert judgment.question == args["question"]
    assert judgment.options == args["options"]
    assert [%{provider_call_id: nil}] = judgment.provider_result.tool_calls

    bad_args =
      put_in(
        args,
        ["options", Access.at(0), "label"],
        "character:e9fe5f90-c939-4f9e-abee-da235d1eaa45"
      )

    bad = judgment_response("", [judgment_call("ask_author", bad_args)], "question-retry-first")
    good = judgment_response("", [judgment_call("ask_author", args)], "question-retry-good")

    assert {:ok, corrected} =
             JudgmentProtocol.request_judgment(execution([bad, good]), %{}, judgment_input())

    assert corrected.provider_call_count == 2
    assert corrected.question == args["question"]
    assert corrected.options == args["options"]

    assert [%{id: "tool-ask_author:2", provider_call_id: "tool-ask_author"}] =
             corrected.provider_result.tool_calls

    assert :ok =
             AgentNarrativeSource.verify(args["question"], corrected.narrative_source, %{
               "run-question-retry-good" => good.provider_output
             })
  end

  test "重复/带首尾空白的 option value 失败，不补虚构选项" do
    for values <- [["one", "one"], [" one"]] do
      options = Enum.map(values, &%{value: &1, label: "方向"})

      bad =
        judgment_response("", [
          judgment_call("ask_author", %{question: "选哪一个？", options: options})
        ])

      assert {:error, {:judgment_protocol_violation, :question_option_values_invalid}, _state} =
               JudgmentProtocol.request_judgment(execution([bad]), %{}, judgment_input())
    end
  end

  test "合法工具也不能混返或重复；旧 reply/await_author 字段与 native 探索拒绝" do
    ask = judgment_call("ask_author", %{question: "选择？", options: []})

    reg =
      judgment_call("register_author_content", %{
        author_content_source_ref: "source-of-mixed-tools",
        dialogue_goal: "登记"
      })

    for calls <- [
          [ask, reg],
          [ask, ask],
          [judgment_call("chapter_read", %{query: "one"})],
          [
            judgment_call("judgment_decision", %{
              action: "reply",
              author_reasoning: "回复",
              dialogue_goal: "问答"
            })
          ],
          [
            judgment_call("judgment_decision", %{
              action: "await_author",
              author_reasoning: "提问",
              dialogue_goal: "判断"
            })
          ],
          [judgment_call("ask_author", %{question: "选择？", options: [], record_only: true})]
        ] do
      assert {:error, _, _state} =
               JudgmentProtocol.request_judgment(
                 execution([judgment_response("说明", calls)]),
                 %{},
                 judgment_input()
               )
    end
  end

  test "原文登记使用明确来源；不再要求旧 reply/capability_gap 联合字段" do
    args = %{
      author_content_source_ref: "previous",
      dialogue_goal: "登记资料"
    }

    result = judgment_response("按原文生成候选。", [judgment_call("register_author_content", args)])

    previous_input =
      judgment_input()
      |> Map.put(:author_text, "旧资料完整原文：鲸脂三份，松脂一份。")
      |> Map.put(:source_input_ref, "previous")

    assert {:ok, transcript} = JudgmentProtocol.transcript_for_production(previous_input)
    input = judgment_input() |> Map.put(:transcript, transcript)

    assert {:ok, %{action: "author_content_registration", author_content_source_ref: "previous"}} =
             JudgmentProtocol.request_judgment(
               execution([result]),
               %{},
               input
             )

    assert {:error, {:author_content_registration_invalid, :source_not_available}, _state} =
             JudgmentProtocol.request_judgment(execution([result]), %{}, judgment_input())

    for content <- [nil, ""] do
      without_narrative =
        judgment_response(content, [judgment_call("register_author_content", args)])

      assert {:ok,
              %{action: "author_content_registration", narrative: nil, narrative_source: nil}} =
               JudgmentProtocol.request_judgment(execution([without_narrative]), %{}, input)

      assert {:error, {:author_content_registration_invalid, :source_not_available}, _state} =
               JudgmentProtocol.request_judgment(
                 execution([without_narrative]),
                 %{},
                 judgment_input()
               )
    end

    assert {:error, {:judgment_protocol_violation, :judgment_narrative_required}, _state} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("   ", [judgment_call("register_author_content", args)])
               ]),
               %{},
               input
             )

    bad =
      judgment_response("说明", [
        judgment_call("register_author_content", Map.put(args, :body, "替代正文"))
      ])

    assert {:error, {:judgment_protocol_violation, :invalid_tool_arguments}, _state} =
             JudgmentProtocol.request_judgment(execution([bad]), %{}, judgment_input())
  end

  test "方向与缺口有明确工具来源，不从正文提取" do
    args = %{
      candidate_directions: [%{title: " 逆转 ", pitch: "保留代价\n", tone_tags: []}]
    }

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("两个取舍中的一种。", [
                   judgment_call("propose_creative_directions", args)
                 ])
               ]),
               %{},
               judgment_input()
             )

    assert judgment.action == "creative_directions"
    assert judgment.candidate_directions == args.candidate_directions

    gap =
      judgment_call("report_capability_gap", %{
        dialogue_goal: "修改角色身份",
        missing_effect: "主档案字段修改"
      })

    assert {:ok, %{action: "capability_gap"}} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("当前只能记录演化记忆。", [gap])]),
               %{},
               judgment_input()
             )
  end

  @tag :r06_content
  test "会话控制正文只绑定完整原生 content，内部探索仍不产生正文" do
    text = "  先提出大纲候选，不会保存或写入作品。\r\n"

    args = %{
      action: "execute",
      capability: "plot_outline",
      dialogue_goal: "规划大纲"
    }

    tool = judgment_call("judgment_decision", args)

    protocol_input =
      judgment_input(
        capabilities: ["plot_outline"],
        explore: true,
        explore_tools: ["chapter_read"]
      )

    source = judgment_response(text, [tool])

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([source]), %{}, protocol_input)

    assert judgment.narrative == text
    assert judgment.capability == "plot_outline"
    assert judgment.provider_call_count == 1
    assert judgment.narrative_source.source_type == "provider_output"
    assert judgment.narrative_source.source_byte_range == %{start: 0, length: byte_size(text)}
    refute Map.has_key?(judgment.narrative_source, :tool_call_narrative_field)
    assert judgment.reply_record.raw_content == text
    assert judgment.reply_record.response_kind == "structured_tool"
    assert judgment.reply_record.model_interpretation == args
    assert_bound_narrative(judgment.narrative_source, text, source.provider_output)

    read_call =
      judgment_call("judgment_decision", %{
        action: "explore",
        explore_request: %{tool: "chapter_read", query: "第一章"}
      })

    for content <- [text, "另一份说明。", "  "] do
      assert {:error, {:judgment_protocol_violation, :author_narrative_content_conflict}, state} =
               JudgmentProtocol.request_judgment(
                 execution([judgment_response(content, [read_call])]),
                 %{},
                 protocol_input
               )

      assert state.provider_call_count == 2
      assert Enum.all?(validation_blocks(state.judgment_transcript), &(&1.status == "failed"))
    end
  end

  test "合法执行不以可选过程说明为准入条件，保留原始调用与执行依据" do
    args = %{action: "execute", capability: "plot_outline", dialogue_goal: "规划大纲"}
    call = judgment_call("judgment_decision", args)
    input = judgment_input(capabilities: ["plot_outline"])

    for content <- [nil, ""] do
      response = judgment_response(content, [call], "execute-no-narrative")

      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(execution([response]), %{}, input)

      assert judgment.action == "execute"
      assert judgment.capability == "plot_outline"
      assert judgment.dialogue_goal == args.dialogue_goal
      assert judgment.provider_call_count == 1
      assert judgment.narrative == nil
      assert judgment.narrative_source == nil
      assert judgment.reply_record.provider_call_ref == "execute-no-narrative"
      assert judgment.reply_record.model_interpretation == args
      assert judgment.reply_record.raw_content == nil
      assert judgment.reply_record.author_narrative_source == nil
    end
  end

  test "已退役的只读路由不能作为本轮执行能力接收" do
    old =
      judgment_call("judgment_decision", %{
        action: "execute",
        capability: "work_archive_read",
        dialogue_goal: "读取档案"
      })

    assert {:error, {:judgment_protocol_violation, :capability_not_available}, state} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response(nil, [old])]),
               %{},
               judgment_input(capabilities: ["plot_outline"])
             )

    assert {:ok, ir} = AuthoringTranscript.to_request_ir(state.judgment_transcript)
    assert {:ok, []} = RequestIR.pending_call_ids(ir)
    assert Enum.all?(validation_blocks(state.judgment_transcript), &(&1.status == "failed"))
  end

  test "无过程说明不放宽 capability 准入或必需回复" do
    call =
      judgment_call("judgment_decision", %{
        action: "execute",
        capability: "character_evolution",
        dialogue_goal: "规划角色演化"
      })

    assert {:error, {:judgment_protocol_violation, :capability_not_available}, _} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response(nil, [call])]),
               %{},
               judgment_input(capabilities: ["plot_outline"])
             )

    assert {:error, {:judgment_protocol_violation, :judgment_narrative_required}, _} =
             JudgmentProtocol.request_judgment(
               execution([
                 response_with_execution_refs(judgment_response(nil, []), "empty-reply-first"),
                 response_with_execution_refs(judgment_response(nil, []), "empty-reply-last")
               ]),
               %{},
               judgment_input()
             )
  end

  @tag :r06_content
  test "已提供的非法控制正文整份拒收，只接受同窗口纠正后的完整原文" do
    call =
      judgment_call("judgment_decision", %{
        action: "execute",
        capability: "plot_outline",
        dialogue_goal: "规划大纲"
      })

    text = "  让调查员从一张旧账单发现矛盾。\n"
    good = judgment_response(text, [call], "control-content-good")

    for content <- [" \r\n", "[assistant reasoning omitted]\n" <> text] do
      bad = judgment_response(content, [call], "control-content-bad")

      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(
                 execution([bad, good]),
                 %{},
                 judgment_input(capabilities: ["plot_outline"])
               )

      assert judgment.provider_call_count == 2
      assert judgment.narrative == text
      assert judgment.narrative_source.provider_call_ref == "control-content-good"
      assert_bound_narrative(judgment.narrative_source, text, good.provider_output)
      [failed | _] = validation_blocks(judgment.transcript)
      assert failed.call_id == call.id
      assert failed.status == "failed"

      assert Enum.any?(assistant_messages(judgment.transcript), fn message ->
               Enum.any?(message.blocks, &(&1.type == "text" and &1.text == content))
             end) == content not in [nil, ""]
    end
  end

  test "判断退役的作者参数无兼容入口，即使原生正文有效也拒绝" do
    fields = %{action: "execute", capability: "character_design", dialogue_goal: "设计人物"}

    for field <- [:reason, :author_reasoning, :author_narrative],
        value <- ["旧说明。", "", nil] do
      args = Map.put(fields, field, value)
      response = judgment_response("完整原生作者说明。", [judgment_call("judgment_decision", args)])

      assert {:error, {:judgment_protocol_violation, :invalid_tool_arguments}, state} =
               JudgmentProtocol.request_judgment(
                 execution([response]),
                 %{},
                 judgment_input(capabilities: ["character_design"])
               )

      assert state.provider_call_count == 2
    end
  end

  test "有正文执行与无正文探索都校验原调用，不接受被替换的参数、身份或正文" do
    text = "  根据现有材料提出候选。\r\n"

    execute =
      judgment_call("judgment_decision", %{
        action: "execute",
        capability: "character_design",
        dialogue_goal: "设计人物"
      })

    read =
      judgment_call("judgment_decision", %{
        action: "explore",
        explore_request: %{tool: "chapter_read", query: "  第一章\n"}
      })

    for {original, changed_call, content} <- [
          {judgment_response(text, [execute]),
           put_in(execute.arguments.capability, "world_building"), text},
          {judgment_response(text, [execute]), execute, String.trim(text)},
          {judgment_response(text, [execute]), execute, ""},
          {judgment_response("", [read]), put_in(read.arguments.explore_request.query, "另一章"),
           ""},
          {judgment_response("", [read]), %{read | id: "forged-native-call"}, ""},
          {judgment_response("原响应仍有正文。", [read]), read, ""}
        ] do
      result = %{original | content: content, tool_calls: [changed_call]}

      assert {:error, {:judgment_protocol_violation, :tool_call_not_bound_to_provider_output},
              state} =
               JudgmentProtocol.request_judgment(
                 execution([result]),
                 %{},
                 judgment_input(
                   capabilities: ["character_design", "world_building"],
                   explore: true,
                   explore_tools: ["chapter_read"]
                 )
               )

      assert state.provider_call_count == 2
      assert Enum.all?(validation_blocks(state.judgment_transcript), &(&1.status == "failed"))
    end
  end

  @tag :r05_explore_contract
  test "能力、已有候选与探索目录按本次事实校验" do
    args = %{
      action: "execute",
      capability: "revise_pending_artifact",
      pending_artifact_ref: "foreign",
      dialogue_goal: "修订"
    }

    result = judgment_response("保留原稿。", [judgment_call("judgment_decision", args)])

    opts = [
      capabilities: ["revise_pending_artifact"],
      pending_artifact_targets: %{"actual" => ["revise_pending_artifact"]}
    ]

    assert {:error, {:pending_artifact_invalid, :target_not_available}, _state} =
             JudgmentProtocol.request_judgment(execution([result]), %{}, judgment_input(opts))

    explore =
      judgment_call("judgment_decision", %{
        action: "explore",
        explore_request: %{tool: "chapter_read", query: "chapter:one"}
      })

    for content <- [nil, ""] do
      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(
                 execution([judgment_response(content, [explore])]),
                 %{},
                 judgment_input(explore: true, explore_tools: ["chapter_read"])
               )

      assert judgment.action == "explore"

      assert Map.take(judgment, [:dialogue_goal, :narrative, :narrative_source, :reply_record]) ==
               %{}

      assert judgment.provider_result.provider_output.content.tool_calls == [explore]
      assert [%{tool_call_id: id}] = judgment.explore_requests
      assert id == explore.id
    end

    assert {:error, {:judgment_protocol_violation, :exploration_not_available}, _state} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("", [explore])]),
               %{},
               judgment_input()
             )
  end

  @tag :r05_explore_contract
  test "非法叙述仅纠错一次，不换用干净字段，最终字节只绑定纠正响应" do
    leak = "character:e9fe5f90-c939-4f9e-abee-da235d1eaa45"
    # 原 b82-g2-observed-target-04 的 Provider reason；保留短引用和部分读取原话。
    c9 =
      "已按页面章序消歧到唯一有已采纳正文的第2章 chapter:22660419（版本 draft:57dceaf4…:2），并读到 1–6000/7000 字符：开篇锚点之后同一整句被逐行重复上百次，构成明显重复写法；作者要求把发现的重复写法改成一段候选且先不保存，故用章级 revise_adopted_content 定向改一段，其余正文由确定性合并逐字保留。剩余 6001–7000 字符尚未读取，会在可见结论中标明覆盖范围与缺口。"

    execute = %{action: "execute", capability: "character_design", dialogue_goal: "设计人物"}
    gap = %{dialogue_goal: "修改身份", missing_effect: "主档案修改"}
    good_text = "  已核对老沈的身份。\n\n请确认这份建议。\n"
    good = response_with_execution_refs(good_text, [], "good", "run-good")

    bad_responses = [
      judgment_response("错误说明", [judgment_call("judgment_decision", %{action: "reply"})], "bad"),
      judgment_response(leak, [], "bad"),
      judgment_response(c9, [], "bad"),
      judgment_response(c9, [judgment_call("judgment_decision", execute)], "bad"),
      judgment_response(leak, [judgment_call("judgment_decision", execute)], "bad"),
      judgment_response(
        leak,
        [judgment_call("judgment_decision", Map.put(execute, :author_reasoning, "安全说明"))],
        "bad"
      ),
      judgment_response("", [judgment_call("ask_author", %{question: leak, options: []})], "bad"),
      judgment_response(
        "",
        [
          judgment_call("ask_author", %{
            question: "你指哪位？",
            options: [%{value: "first", label: leak}]
          })
        ],
        "bad"
      ),
      judgment_response(
        "请确认对象。",
        [judgment_call("ask_author", %{question: leak, options: []})],
        "bad"
      ),
      judgment_response(
        "请确认对象。",
        [
          judgment_call("ask_author", %{
            question: "你指哪位？",
            options: [%{value: "first", label: leak}]
          })
        ],
        "bad"
      ),
      judgment_response(leak, [judgment_call("report_capability_gap", gap)], "bad")
    ]

    for bad <- bad_responses do
      bad = response_with_execution_refs(bad, "bad")

      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(
                 execution([bad, good]),
                 %{},
                 judgment_input(capabilities: ["character_design"])
               )

      assert judgment.provider_call_count == 2
      assert judgment.narrative == good_text
      assert judgment.narrative_source.provider_call_ref == "good"

      assert_bound_narrative(judgment.narrative_source, good_text, good.provider_output)

      assert_receive {:provider_request, _}
      assert_receive {:provider_request, corrected}

      if match?([%{arguments: %{action: "reply"}}], bad.tool_calls) do
        refute List.last(validation_blocks(corrected)).detail["message"] =~ ~s("action":"execute")
      end

      if bad.tool_calls == [] do
        assert validation_text(List.last(corrected.messages)) =~ "作者叙述"
        refute validation_text(List.last(corrected.messages)) =~ leak
      else
        assert Enum.any?(List.last(corrected.messages).blocks, fn block ->
                 block.type == "validation_result" and block.status == "failed" and
                   block.call_id == hd(bad.tool_calls).id
               end)
      end

      refute_receive {:provider_request, _}, 10
    end

    assert {:error, {:judgment_protocol_violation, :author_visible_narrative_invalid}, state} =
             JudgmentProtocol.request_judgment(
               execution([
                 response_with_execution_refs(leak, [], "invalid-first", "run-invalid-first"),
                 response_with_execution_refs(leak, [], "invalid-last", "run-invalid-last")
               ]),
               %{},
               judgment_input()
             )

    assert state.provider_call_count == 2
  end

  test "计划运行拒绝旧工具和混合调用，合法提问保留作者可见原文" do
    input = main_plan_input(judgment_input(), :revision)
    ask = judgment_call("ask_author", %{question: "先改哪一段？", options: []})
    valid = judgment_response("", [ask], "revision-good")
    retired = judgment_call("continuation_decision", %{action: "continue", guidance: "补足结尾"})

    for invalid <- [
          judgment_response("按原目标继续。", [retired], "revision-retired"),
          judgment_response("", [ask, retired], "revision-mixed")
        ] do
      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(execution([invalid, valid]), %{}, input)

      assert judgment.action == "await_author"
      assert judgment.narrative == "先改哪一段？"
      assert judgment.provider_call_count == 2
      validations = validation_blocks(judgment.transcript)
      assert length(validations) == max(1, length(invalid.tool_calls)) + 1
      assert Enum.all?(Enum.drop(validations, -1), &(&1.status == "failed"))
      assert List.last(validations).status == "passed"
      assert is_nil(Map.get(judgment, :plan_result))
    end
  end

  test "判断入口拒绝缺失输入配对或运行身份，已有历史与父回合也不能补来源" do
    run = %{run_id: "run-explicit-judgment", parent_turn_ref: "turn:old-parent"}
    valid = %{judgment_input() | options: [plan_run: run]}
    assert {:ok, previous} = JudgmentProtocol.transcript_for_production(valid)
    provider = %Execution{result_fn: fn _ -> flunk("缺身份或作者来源不得调用 Provider") end}

    for {text, ref} <- [
          {valid.author_text, nil},
          {nil, valid.source_input_ref},
          {nil, nil},
          {" \r\n ", valid.source_input_ref},
          {valid.author_text, " \r\n "},
          {123, valid.source_input_ref}
        ],
        history <- [nil, previous] do
      invalid =
        Map.merge(valid, %{author_text: text, source_input_ref: ref, transcript: history})

      assert {:error, :invalid_author_input} =
               JudgmentProtocol.request_judgment(provider, %{}, invalid)
    end

    for options <- [
          [],
          [plan_run: %{}],
          [plan_run: %{work_id: "work-without-run"}],
          [plan_run: %{parent_turn_ref: "turn:parent-without-run"}],
          [plan_run: %{run_id: "  "}]
        ] do
      assert {:error, :missing_run_envelope} =
               JudgmentProtocol.request_judgment(provider, %{}, %{valid | options: options})
    end
  end

  test "缺少作者来源的计划修订不能冒充作者新输入" do
    input =
      judgment_input()
      |> main_plan_input(:revision)
      |> Map.drop([:author_text, :source_input_ref])

    provider = %Execution{result_fn: fn _ -> flunk("没有来源时不应派发") end}

    assert {:error, :invalid_author_input} =
             JudgmentProtocol.request_judgment(provider, %{}, input)
  end

  test "后继判断只继承有效状态与真实材料，不复制已替代的结束运行状态" do
    old_input =
      judgment_input()
      |> put_in([:scope, :facts, :work, :title], "旧作品状态")
      |> put_in([:scope, :coverage], %{work: %{status: "complete"}})
      |> Map.put(:author_text, "保留渡口伏笔，只讨论人物动机。")

    {:ok, old_segment} = JudgmentProtocol.transcript_for_production(old_input)

    old_segment =
      old_segment
      |> AuthoringTranscript.append_assistant("先核对第一章。", [
        RequestIR.tool_call_block(
          "judgment_decision",
          %{
            action: "explore",
            explore_request: %{tool: "chapter_read", query: "第01章"}
          },
          "old-read"
        )
      ])
      |> AuthoringTranscript.append_observation("old-read", %{
        status: "ok",
        source_refs: [%{ref: "chapter:01"}],
        content: %{summary: "真实材料：铜铃尚未揭晓。"}
      })

    old_run = Keyword.fetch!(old_input.options, :plan_run)
    current_run = %{old_run | run_id: "run-next-state", parent_turn_ref: "turn-next-state"}

    next_input =
      judgment_input(plan_run: current_run)
      |> put_in([:scope, :facts, :work, :title], "当前作品状态")
      |> put_in([:scope, :coverage], %{work: %{status: "complete"}})
      |> Map.put(:author_text, "继续核对伏笔，不修改正文。")

    history_for = fn segment, status ->
      rows =
        segment.messages
        |> Enum.reject(&(&1.role == "application_base"))
        |> Enum.with_index(2)
        |> Enum.map(fn {message, sequence} ->
          Map.merge(segment.run, %{
            sequence: sequence - 1,
            run_sequence: sequence,
            run_status: status,
            format_version: "authoring-session-message/v1",
            role: message.role,
            message: message
          })
        end)

      %{
        rows: rows,
        refs: %{
          base_refs: segment.base_refs,
          observation_refs: segment.observation_refs,
          used_refs: []
        }
      }
    end

    request_for = fn segment, status, input ->
      JudgmentProtocol.request_for_production(
        Map.put(input, :session_history, history_for.(segment, status))
      )
    end

    source = request_for.(old_segment, "completed", next_input)
    assert Enum.count(source.messages, &(&1.role == "scope_update")) == 2
    assert {:ok, selected} = RequestIR.select_supply(source)

    assert [%{canonical_ref: %{run_id: "run-next-state"}}] =
             Enum.filter(selected.messages, &(&1.role == "scope_update"))

    for target <- ~w(chat_completions anthropic_messages responses_api) do
      assert {:ok, body} = Projection.project(source, target)
      wire = Jason.encode!(body)
      assert wire =~ "保留渡口伏笔，只讨论人物动机。"
      assert wire =~ "继续核对伏笔，不修改正文。"
      assert wire =~ "铜铃尚未揭晓。"
      assert wire =~ "old-read"
      assert wire =~ "当前作品状态"
      refute wire =~ "旧作品状态"
    end

    # The closed tool group may still be maintained; the retired scope may not.
    assert {:ok, %{covers: %{message_refs: [], call_ids: ["old-read"]}}} =
             NovelApplication.TranscriptCompaction.plan_maintenance(source,
               keep_recent_items: 0,
               deterministic_only: true
             )

    for {status, input} <- [
          {"awaiting_author", next_input},
          {"completed", put_in(next_input.scope.coverage, %{work: %{status: "unavailable"}})}
        ] do
      request = request_for.(old_segment, status, input)
      assert {:ok, selected} = RequestIR.select_supply(request)
      assert Enum.count(selected.messages, &(&1.role == "scope_update")) == 2
    end

    # Once a newer authoritative state has actually replaced the old one,
    # a later unavailable read is not a reason to restore a stale snapshot.
    assert {:ok, continued} = AuthoringTranscript.from_request_ir(source)

    unavailable =
      next_input
      |> Map.put(:transcript, continued)
      |> put_in([:scope, :facts], %{})
      |> put_in([:scope, :coverage], %{work: %{status: "unavailable"}})
      |> JudgmentProtocol.request_for_production()

    assert Enum.count(unavailable.messages, &(&1.role == "scope_update")) == 3
    assert {:ok, selected} = RequestIR.select_supply(unavailable)

    assert [%{canonical_ref: %{run_id: "run-next-state"}} = active] =
             Enum.filter(selected.messages, &(&1.role == "scope_update"))

    assert hd(active.blocks).content["coverage"]["work"]["status"] == "unavailable"
    assert {:ok, body} = Projection.project(unavailable, "chat_completions")
    refute Jason.encode!(body) =~ "旧作品状态"

    # A real operation-local finding is not a replaceable runtime state.
    material_input =
      Map.put(old_input, :finding_source, %{receipt_id: "finding-receipt", text: "独立改写依据"})

    material_input =
      material_input
      |> Map.put(:scope_source_refs, ["finding-receipt"])
      |> Map.update!(:supplied_context_refs, &(&1 ++ ["finding-receipt"]))

    assert {:ok, material} = JudgmentProtocol.transcript_for_production(material_input)
    material_request = request_for.(material, "completed", next_input)
    assert {:ok, selected} = RequestIR.select_supply(material_request)

    assert [historical, active] = Enum.filter(selected.messages, &(&1.role == "scope_update"))
    assert active.canonical_ref.run_id == current_run.run_id
    assert historical.canonical_ref.run_id == old_run.run_id
    assert [%{content: historical_content}] = historical.blocks
    refute Map.has_key?(historical_content, "facts")
    refute Map.has_key?(historical_content, "operation")
    refute Map.has_key?(historical_content, "context")

    assert historical_content["operation_materials"]["finding_source"] ==
             %{"receipt_id" => "finding-receipt", "text" => "独立改写依据"}

    assert historical_content["goal"]["source_input_ref"] == old_run.parent_turn_ref

    original_scope =
      Enum.find(material_request.messages, fn message ->
        message.role == "scope_update" and message.canonical_ref.run_id == old_run.run_id
      end)

    assert historical.source_refs == original_scope.source_refs
    assert Enum.any?(historical.source_refs, &(&1.ref == "finding-receipt"))
    assert historical_content["historical_origin"]["run_id"] == old_run.run_id

    assert historical_content["operation_materials"] ==
             hd(original_scope.blocks).content["operation_materials"]

    assert {:error, _} = RequestIR.validate_used_refs(selected, ["finding-receipt"])

    for target <- ~w(chat_completions anthropic_messages responses_api) do
      assert {:ok, body} = Projection.project(material_request, target)
      wire = Jason.encode!(body)
      assert wire =~ "独立改写依据"
      assert wire =~ "历史操作材料"
      assert wire =~ "非当前授权"
      refute wire =~ "旧作品状态"
    end

    assert {:ok, :nothing_to_compact} =
             NovelApplication.TranscriptCompaction.plan_maintenance(material_request,
               keep_recent_items: 0,
               deterministic_only: true
             )
  end

  test "续行保留完整 canonical，三 wire 仅供给当前状态与全部作者原文" do
    author_a =
      "接着第02章往下写一段正文\n" <>
        "资料标识：0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef；source_hash 是作者原文中的词。"

    author_b = "把第02章写得更紧凑些"

    first_input =
      judgment_input()
      |> Map.put(:author_text, author_a)
      |> Map.put(:source_input_ref, "author-turn-a")

    assert {:ok, first_transcript} = JudgmentProtocol.transcript_for_production(first_input)
    first_request = JudgmentProtocol.request_for_production(first_input)

    next_input =
      first_input
      |> Map.put(:author_text, author_b)
      |> Map.put(:source_input_ref, "author-turn-b")
      |> put_in([:scope, :context, :open_behavior_summary], "第02章需要压缩。")
      |> Map.put(:transcript, first_transcript)
      |> Map.put(:scope_change_reason, "run_scope_changed")

    assert {:ok, next_transcript} = JudgmentProtocol.transcript_for_production(next_input)
    next_request = JudgmentProtocol.request_for_production(next_input)
    assert {:ok, duplicate_transcript} = JudgmentProtocol.transcript_for_production(next_input)
    duplicate_request = JudgmentProtocol.request_for_production(next_input)

    assert Enum.take(next_request.messages, length(first_request.messages)) ==
             first_request.messages

    author_texts =
      next_request.messages
      |> Enum.filter(&(&1.role == "user" and &1.provenance == "author"))
      |> Enum.map(&Projection.text_of(&1.blocks))

    assert author_texts == [author_a, author_b]
    assert next_request.messages == duplicate_request.messages
    assert next_transcript.messages == duplicate_transcript.messages

    scope = AuthoringTranscript.current_scope(next_transcript)
    assert scope.versions["scope_revision"] == 2
    assert scope.versions["change_reason"] == "run_scope_changed"
    assert scope.source_refs == [%{ref: "work:work-judgment-fixture"}]

    refute Map.has_key?(scope.content["operation"], "author_content_sources")

    assert {:ok, internal_sources} = AuthorContentRegistration.author_sources(next_request)

    assert Enum.sort_by(internal_sources, & &1.ref) ==
             Enum.map([{"author-turn-a", author_a}, {"author-turn-b", author_b}], fn {ref, raw} ->
               %{ref: ref, source_hash: :crypto.hash(:sha256, raw) |> Base.encode16(case: :lower)}
             end)

    checkpoint =
      next_transcript
      |> AuthoringCheckpoint.checkpoint()
      |> Jason.encode!()
      |> Jason.decode!()

    assert {:ok, restored} = AuthoringTranscript.restore(checkpoint)
    restored_input = Map.put(next_input, :transcript, restored)
    assert {:ok, restored_transcript} = JudgmentProtocol.transcript_for_production(restored_input)
    restored_request = JudgmentProtocol.request_for_production(restored_input)
    assert restored_transcript.messages == next_transcript.messages

    # Historical canonical snapshots produced by the old directory contract
    # remain immutable; their retired derived directory must not be supplied.
    archived_messages =
      Enum.map(next_request.messages, fn
        %{role: "scope_update", versions: %{"scope_revision" => revision}, blocks: [block]} =
            message ->
          refs = Enum.take([%{"ref" => "author-turn-a"}, %{"ref" => "author-turn-b"}], revision)
          block = put_in(block.content["operation"]["author_content_sources"], refs)
          %{message | blocks: [block]}

        message ->
          message
      end)

    archived = %{next_request | messages: archived_messages}
    assert :ok = RequestIR.validate(archived)
    assert archived.messages != next_request.messages
    assert {:ok, ^internal_sources} = AuthorContentRegistration.author_sources(archived)

    Enum.each(~w(chat_completions anthropic_messages responses_api), fn target ->
      assert {:ok, projected} = expected = Projection.project(next_request, target)
      assert Projection.project(duplicate_request, target) == expected
      assert Projection.project(restored_request, target) == expected
      assert Projection.project(archived, target) == expected

      messages = Map.get(projected, :messages) || Map.fetch!(projected, :input)

      texts =
        Enum.flat_map(messages, fn
          %{role: "user", content: text} when is_binary(text) -> [text]
          %{role: "user", content: blocks} -> Enum.map(blocks, & &1.text)
          _message -> []
        end)

      scopes =
        for text <- texts,
            String.starts_with?(text, "【应用数据 · scope_update ·"),
            [_header, _version, _sources, json] = String.split(text, "\n", parts: 4),
            do: Jason.decode!(json)

      assert Enum.all?(scopes, &(not Map.has_key?(&1["operation"], "author_content_sources")))

      source_pairs =
        texts
        |> Enum.chunk_every(2, 1, :discard)
        |> Enum.filter(fn [label, _text] ->
          String.starts_with?(label, "【应用数据·作者原文来源】")
        end)

      assert source_pairs == [
               ["【应用数据·作者原文来源】" <> Jason.encode!("author-turn-a"), author_a],
               ["【应用数据·作者原文来源】" <> Jason.encode!("author-turn-b"), author_b]
             ]

      assert Enum.count(texts, &(&1 == author_a)) == 1
      assert Enum.count(texts, &(&1 == author_b)) == 1
    end)
  end

  test "steer 后先进入计划修订也记录同一原文与来源，重复构造不重写历史" do
    initial = JudgmentProtocol.request_for_production(judgment_input())
    {:ok, transcript} = AuthoringTranscript.from_request_ir(initial)
    raw = "  先重试 Ω\n只改第二段。\t "
    run = judgment_input().options[:plan_run]

    input =
      Map.merge(judgment_input(), %{
        transcript: transcript,
        author_text: raw,
        source_input_ref: "author-turn:steer:2",
        author_turn: %{origin: "author_choice", question_ref: "question:retry"},
        revision_reason: "正文执行失败",
        options: [plan_run: %{run | goal: %{text: "应用归纳的续行目标", version: 2}}]
      })
      |> main_plan_input(:revision)

    request = JudgmentProtocol.request_for_production(input)
    assert Enum.take(request.messages, length(initial.messages)) == initial.messages
    author = request.messages |> Enum.filter(&(&1.role == "user")) |> List.last()
    assert author.blocks == [%{type: "text", text: raw}]
    assert author.source_refs == [%{ref: "author-turn:steer:2"}]
    assert author.author_turn["question_ref"] == "question:retry"

    {:ok, continued} = AuthoringTranscript.from_request_ir(request)
    repeated_input = %{input | transcript: continued}
    repeated = JudgmentProtocol.request_for_production(repeated_input)
    assert {:ok, canonical} = AuthoringTranscript.to_request_ir(continued)
    assert Enum.take(repeated.messages, length(canonical.messages)) == canonical.messages

    assert Enum.filter(repeated.messages, &(&1.role == "user")) ==
             Enum.filter(canonical.messages, &(&1.role == "user"))

    assert {:error, :author_input_conflict} =
             JudgmentProtocol.request_judgment(
               %Execution{result_fn: fn _ -> flunk("conflicting author input dispatched") end},
               %{},
               %{repeated_input | author_text: String.trim(raw)}
             )
  end

  test "传输重试保留原请求，和结构纠正共享一次额度" do
    assert {:ok, %{provider_call_count: 2}} =
             JudgmentProtocol.request_judgment(
               execution([{:error, %{type: :timeout}}, judgment_response("已恢复。", [])]),
               %{},
               judgment_input()
             )

    assert_received {:provider_request, first}
    assert_received {:provider_request, second}
    assert first == second

    invalid = judgment_response("错误动作", [judgment_call("not_registered", %{})])

    assert {:error, %{type: :timeout}, _state} =
             JudgmentProtocol.request_judgment(
               execution([invalid, {:error, %{type: :timeout}}]),
               %{},
               judgment_input()
             )

    assert_received {:provider_request, original}
    assert_received {:provider_request, corrected}
    assert length(corrected.messages) == length(original.messages) + 2
    refute_receive {:provider_request, _}, 10
  end

  test "首次校验失败后传输错误：保留首个 assistant 与失败校验，实际调用为二" do
    invalid =
      response_with_execution_refs(
        "错误动作",
        [judgment_call("not_registered", %{})],
        "invalid",
        "run-invalid"
      )

    assert {:error, %{type: :timeout}, state} =
             JudgmentProtocol.request_judgment(
               execution([invalid, {:error, %{type: :timeout}}]),
               %{},
               judgment_input()
             )

    assert state.provider_call_count == 2
    transcript = state.judgment_transcript

    assert [assistant] = assistant_messages(transcript)
    assert assistant.provider_call_ref == "invalid"

    assert [validation] = validation_blocks(transcript)
    assert validation.status == "failed"
    assert validation.reason_code == "tool_not_in_profile"

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, _second}
    refute_receive {:provider_request, _third}, 10
  end

  test "全部传输错误不伪造 assistant/tool 响应，实际调用仍为二" do
    assert {:error, %{type: :timeout}, state} =
             JudgmentProtocol.request_judgment(
               execution([{:error, %{type: :timeout}}, {:error, %{type: :timeout}}]),
               %{},
               judgment_input()
             )

    assert state.provider_call_count == 2
    transcript = state.judgment_transcript

    assert assistant_messages(transcript) == []
    assert tool_call_blocks(transcript) == []
    assert validation_blocks(transcript) == []

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, _second}
    refute_receive {:provider_request, _third}, 10
  end

  test "未创建 IR 的零调用前置错误保持纯错误且不虚增计数" do
    assert {:error, :provider_execution_required} =
             JudgmentProtocol.request_judgment(%Execution{result_fn: nil}, %{}, judgment_input())

    refute_receive {:provider_request, _}, 10
  end

  test "已创建合法前缀的请求构造失败保留前缀，调用数不虚增" do
    # 现役请求构造门：canonical IR 里不能有未闭合的 pending tool_call
    # （`RequestIR.prepare_request/2` → `validate_request_ready/1`）。旧能力门
    # `{:unsupported_capability, missing}` 已随能力目录退役。这里先用真实判断入口
    # 生成合法前缀（含真实 scope），再在末尾追加无观察的 tool_call：scope 未变，
    # 请求不会再追加消息，唯一失败点就是「请求未 ready」，从而验证同一不变量：
    # 前缀保留、无新增协议块、零真实调用。
    assert {:ok, base} = JudgmentProtocol.transcript_for_production(judgment_input())

    prefix =
      AuthoringTranscript.append_provider_result(base, %{
        content: "",
        tool_calls: [
          %{
            id: "call-prefix-1",
            name: "chapter_read",
            arguments: %{"query" => "前缀取证"}
          }
        ],
        provider_call_ref: "pcall-prefix-1",
        provider_run_ref: "prun-prefix-1"
      })

    assert {:error, {:pending_tool_calls, ["call-prefix-1"]}, state} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("不应调用", [])]),
               %{},
               judgment_input() |> Map.put(:transcript, prefix)
             )

    assert state.provider_call_count == 0
    transcript = state.judgment_transcript

    # 既有前缀逐条保留，未因构造失败新增 assistant/tool_call/校验块。
    assert Enum.take(transcript.messages, length(prefix.messages)) == prefix.messages
    assert length(assistant_messages(transcript)) == length(assistant_messages(prefix))
    assert length(tool_call_blocks(transcript)) == length(tool_call_blocks(prefix))
    assert validation_blocks(transcript) == []
    refute_receive {:provider_request, _}, 10
  end

  test "修订终局拒绝保留既有历史前缀，只计本次调用且不倒写已 passed 校验" do
    ask = judgment_call("ask_author", %{"question" => "先改哪一段？", "options" => []})

    assert {:ok, first} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("", [ask])]),
               %{},
               judgment_input()
             )

    assert_receive {:provider_request, _prior_request}
    assert [passed] = validation_blocks(first.transcript)
    assert passed.status == "passed"

    input =
      judgment_input()
      |> Map.put(:transcript, first.transcript)
      |> main_plan_input(:revision)

    invalid = judgment_response("坏响应", [judgment_call("not_registered", %{})], "bad-revision")

    assert {:error, {:judgment_protocol_violation, _}, meta} =
             JudgmentProtocol.request_judgment(execution([invalid, invalid]), %{}, input)

    assert meta.provider_call_count == 2
    assert length(assistant_messages(meta.judgment_transcript)) == 3
    assert [^passed, failed_second, failed_third] = validation_blocks(meta.judgment_transcript)
    assert failed_second.status == "failed"
    assert failed_third.status == "failed"
    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, _second}
    refute_receive {:provider_request, _third}, 10
  end

  test "其它校验 reason 的纠错文案保持原样（不混入合法组合指引）" do
    first = judgment_response("", [judgment_call("judgment_decision", %{action: "execute"})])
    second = judgment_response("已按原目标继续。", [])

    assert {:ok, %{action: "reply", provider_call_count: 2}} =
             JudgmentProtocol.request_judgment(execution([first, second]), %{}, judgment_input())

    # invalid_tool_arguments 走参数 schema 专用纠错（不含合法组合指引）；仍允许一次纠正后继续。
    assert_receive {:provider_request, _}
    assert_receive {:provider_request, corrected}
    correction = validation_text(List.last(corrected.messages))
    assert correction =~ "工具参数未通过 schema 校验"
    refute correction =~ JudgmentToolContract.legal_combination_guidance()
  end

  test "M13：只有推理占位内容视为空回复，纠错后可修复；仍空则诚实拒绝" do
    placeholder =
      judgment_response("[assistant reasoning omitted]", [])
      |> response_with_execution_refs("m13-first")

    good =
      judgment_response("已按你刚才说的收下，先留在对话里。", [])
      |> response_with_execution_refs("m13-good")

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([placeholder, good]),
               %{},
               judgment_input()
             )

    assert judgment.action == "reply"
    assert judgment.narrative == "已按你刚才说的收下，先留在对话里。"
    assert judgment.provider_call_count == 2

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, corrected}
    correction = validation_text(List.last(corrected.messages))
    assert correction =~ "judgment_narrative_required"
    assert correction =~ "必须给出非空 content"

    assert {:error, {:judgment_protocol_violation, :judgment_narrative_required}, _state} =
             JudgmentProtocol.request_judgment(
               execution([placeholder, response_with_execution_refs(placeholder, "m13-last")]),
               %{},
               judgment_input()
             )
  end

  test "M13：占位行后附真实文本时去掉占位行，保留可追溯真实内容" do
    text = "[assistant reasoning internal]\n我收到了，这条先留在对话里。"
    result = judgment_response(text, [])

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([result]), %{}, judgment_input())

    assert judgment.narrative == "我收到了，这条先留在对话里。"
    refute judgment.narrative =~ "assistant reasoning"

    assert :ok =
             AgentNarrativeSource.verify(judgment.narrative, judgment.narrative_source, %{
               "run-call-1" => result.provider_output
             })
  end

  test "能力缺口与作者裁决由当前工具契约分别声明" do
    prompt = JudgmentProtocol.request_for_production(judgment_input())
    ask = Enum.find(prompt.tools, &(&1.name == "ask_author"))
    gap = Enum.find(prompt.tools, &(&1.name == "report_capability_gap"))
    assert ask.description =~ "能力缺口必须用 report_capability_gap"
    assert gap.description =~ "不以 ask_author 代替"
  end

  test "证据纪律规则在判断 prompt 中唯一且明确" do
    prompt = JudgmentProtocol.request_for_production(judgment_input())
    content = first_text(prompt)

    assert String.split(content, "## 对象与版本证据纪律（先取证/消歧，再操作）") |> length() == 2
    assert content =~ "只能引用本轮上下文或观察中真实列出的 ref"
    assert content =~ "不得编造 ref"
    assert content =~ "真实交付结果、对象及来源关系确定本轮意图"
    assert content =~ "候选数量不代表语义歧义"
    assert content =~ "不得只按列表位置或时间先后猜 ref"
    assert content =~ "跨轮回指、纠正或切换"
    assert content =~ "只有取证后仍存在影响操作的真实对象或范围歧义才用 ask_author"
    assert content =~ "定位明确不免除读取、版本、范围及权限校验"
    refute content =~ "pending_adoption_count > 1"
    assert content =~ "修改权威版本"
    assert content =~ "只讨论/比较时不改变 canon"
    assert content =~ "不得把建议包装成系统已定"

    decision = Enum.find(prompt.tools, &(&1.name == "judgment_decision"))
    assert decision.description =~ "对象/版本操作只引用上下文中真实存在的 ref"

    # 材料完整性沿现有 common 语义真源供给，输出协议不再复制同一业务规则。
    assert content =~ NovelCommon.AuthoringSemantics.shared_rules()
    assert content =~ "摘要/预览/段落节选/部分页不能当作相应材料的全文"
    assert String.split(content, "材料齐全程度决定事实判断的边界") |> length() == 2
  end

  test "引用不存在的目标 ref：纠错给出真实 ref/取证指引，修复后可执行" do
    ghost =
      execute_call(%{
        "capability" => "revise_pending_artifact",
        "pending_artifact_ref" => "as_ghost"
      })

    real =
      execute_call(%{
        "capability" => "revise_pending_artifact",
        "pending_artifact_ref" => "as_real"
      })

    opts = [
      capabilities: ["revise_pending_artifact"],
      pending_artifact_targets: %{"as_real" => ["revise_pending_artifact"]}
    ]

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("按作者要求修改。", [ghost]),
                 judgment_response("按作者要求修改。", [real])
               ]),
               %{},
               judgment_input(opts)
             )

    assert judgment.action == "execute"
    assert judgment.pending_artifact_ref == "as_real"
    assert judgment.provider_call_count == 2

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, corrected}
    correction = validation_text(List.last(corrected.messages))
    assert correction =~ "target_not_available"
    assert correction =~ "只能引用当前上下文/观察中真实列出的"
    assert correction =~ "session_adoptions"
    assert correction =~ "不得编造 ref"
  end

  test "引用不存在的目标 ref 且纠正后仍不存在 → 终局拒绝仍保留两次实际调用与失败校验" do
    arguments = %{
      "action" => "execute",
      "capability" => "revise_pending_artifact",
      "pending_artifact_ref" => "as_ghost",
      "dialogue_goal" => "修改候选"
    }

    first_call = %{judgment_call("judgment_decision", arguments) | id: "tool-ghost-1"}

    second_call = %{judgment_call("judgment_decision", arguments) | id: "tool-ghost-2"}

    opts = [
      capabilities: ["revise_pending_artifact"],
      pending_artifact_targets: %{"as_real" => ["revise_pending_artifact"]}
    ]

    assert {:error, {:pending_artifact_invalid, :target_not_available}, state} =
             JudgmentProtocol.request_judgment(
               execution([
                 response_with_execution_refs(
                   "按作者要求修改。",
                   [first_call],
                   "pcall-ghost-1",
                   "prun-ghost-1"
                 ),
                 response_with_execution_refs(
                   "按作者要求修改。",
                   [second_call],
                   "pcall-ghost-2",
                   "prun-ghost-2"
                 )
               ]),
               %{},
               judgment_input(opts)
             )

    assert state.provider_call_count == 2
    transcript = state.judgment_transcript

    assistants = assistant_messages(transcript)
    assert length(assistants) == 2
    assert Enum.map(assistants, & &1.provider_call_ref) == ["pcall-ghost-1", "pcall-ghost-2"]
    assert Enum.map(assistants, & &1.provider_run_ref) == ["prun-ghost-1", "prun-ghost-2"]

    assert [first, second] = tool_call_blocks(transcript)
    assert first.call_id == "tool-ghost-1"
    assert second.call_id == "tool-ghost-2"
    assert first.arguments == arguments
    assert second.arguments == arguments

    validations = validation_blocks(transcript)
    assert length(validations) == 2
    assert Enum.all?(validations, &(&1.status == "failed"))
    assert Enum.all?(validations, &(&1.reason_code == "target_not_available"))
    assert Enum.map(validations, & &1.call_id) == ["tool-ghost-1", "tool-ghost-2"]

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, _second}
    refute_receive {:provider_request, _third}, 10
  end

  defp execute_call(overrides) do
    judgment_call(
      "judgment_decision",
      Map.merge(
        %{"action" => "execute", "dialogue_goal" => "修改候选"},
        overrides
      )
    )
  end

  test "作者仅收下资料与实际讨论由单一业务规则区分，输出段只保留原生形状" do
    request = JudgmentProtocol.request_for_production(judgment_input())
    content = Projection.system_text(request.system)
    [policy, output] = String.split(content, "## 决策与输出契约", parts: 2)

    assert policy =~ AuthoringTaskPolicy.judgment_rules()
    assert policy =~ NovelCommon.AuthoringSemantics.shared_rules()
    assert length(String.split(content, NovelCommon.AuthoringSemantics.shared_rules())) == 2
    assert request.system.run_role == "judgment"
    assert policy =~ AuthoringTaskPolicy.judgment_operation_rules()
    assert policy =~ "作者正文必须给出可直接阅读的结论"
    assert policy =~ "作者仅要求收下资料且不展开时，只简短确认收到"
    assert policy =~ "作者只要分析、比较或讨论时，给出讨论本身的内容和依据"
    assert String.split(content, "最终答复收束") |> length() == 2
    assert String.split(content, "零方向菜单、零候选/登记") |> length() == 2

    assert output =~ JudgmentToolContract.legal_combination_guidance()
    assert output =~ JudgmentToolContract.question_response_guidance()
    assert output =~ "工具调用必须使用原生 tool_calls"
    refute output =~ "作者只"
    refute output =~ "修改已有对象"
    refute output =~ "尚未收到作者回答"
    refute output =~ "最终答复收束"
  end

  test "M13：其它厂商 reasoning 占位变体也被去除，不泄漏给作者" do
    text =
      "[Assistant reasoning - internal content, not shown to author]\n" <>
        "作者要求先收下资料；这里只确认收到，不展开。"

    result = judgment_response(text, [])

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([result]), %{}, judgment_input())

    assert judgment.narrative == "作者要求先收下资料；这里只确认收到，不展开。"
    refute judgment.narrative =~ "assistant reasoning"
  end

  test "作者裁决沿当前 ask_author 正式通道交付" do
    content = first_text(JudgmentProtocol.request_for_production(judgment_input()))

    assert content =~ "必须用 ask_author 工具提出具体问题"
    assert content =~ "不能用普通 reply 里的问句或说明代替 ask_author"
    assert String.split(content, "必须用 ask_author 工具提出具体问题") |> length() == 2
  end

  test "task-28 证据/冒充/系统信息/收束规则在判断 prompt 中明确" do
    content = first_text(JudgmentProtocol.request_for_production(judgment_input()))

    # M14：禁止用新建同名/演化候选冒充已有主档案修改
    assert content =~ "修改已有对象的主档案/权威字段"
    assert content =~ "不得把"
    assert content =~ "新建同名对象"
    assert content =~ "演化/记忆候选"
    assert content =~ "不能说“新建档案后他就是主角/就实现了修改”"

    assert content =~ "系统可读的章节目录、章状态、统计、正文/档案材料不得转向作者索取"
    assert content =~ "未提供的目录/统计先 archive_read"
    assert content =~ "不能将未提供材料说成空或不存在"

    # M01：统计只能证明状态，叙事完成与质量结论必须取得相应正文/计划证据。
    assert content =~ "统计只证明进度与可核对状态"
    assert content =~ "这些判断需要相应正文与章计划证据，不得编造未读情节"
    # M03：继续读取不是最终答复
    assert content =~ "继续读取不是最终答复"
    assert content =~ "不得只回“已继续读取/再给结论”"

    # 唯一性（关键规则只出现一次）
    assert String.split(content, "系统可读的章节目录、章状态、统计、正文/档案材料不得转向作者索取") |> length() == 2

    assert String.split(content, "修改已有对象的主档案/权威字段") |> length() == 2
  end

  @tag :r05_explore_contract
  test "M16：explore 的旧目标与执行字段沿原调用纠错，最终只接受纠正的读取请求" do
    good =
      judgment_call("judgment_decision", %{
        "action" => "explore",
        "explore_request" => %{"tool" => "chapter_read", "query" => "第01章：灯楼夜雨"}
      })
      |> Map.put(:id, "corrected-explore")

    opts = [explore: true, explore_tools: ["chapter_read"], capabilities: ["plot_outline"]]

    for {field, value} <- [
          {"capability", "plot_outline"},
          {"dialogue_goal", "取得章节引用"},
          {"author_reasoning", "修订主档案字段前必须读取该 ref 的详情作为当前基线，目录信息不足以支撑修改。"},
          {"author_reasoning", "先查看该 ref。"}
        ] do
      bad =
        good
        |> Map.put(:id, "rejected-explore")
        |> Map.update!(:arguments, &Map.put(&1, field, value))

      corrected_result = judgment_response("", [good], "corrected-provider")

      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(
                 execution([judgment_response("", [bad], "rejected-provider"), corrected_result]),
                 %{},
                 judgment_input(opts)
               )

      assert judgment.action == "explore"
      assert judgment.provider_call_count == 2

      assert Map.take(judgment, [:dialogue_goal, :narrative, :narrative_source, :reply_record]) ==
               %{}

      assert judgment.provider_result == corrected_result
      assert [%{tool_call_id: id}] = judgment.explore_requests
      assert id == good.id

      assert_receive {:provider_request, _first}
      assert_receive {:provider_request, corrected}
      assert [failed] = validation_blocks(corrected)
      assert failed.status == "failed"
      assert failed.reason_code == "invalid_tool_arguments"
      assert failed.call_id == bad.id
      assert [original] = tool_call_blocks(corrected)
      assert original.arguments == bad.arguments
      assert {:ok, []} = RequestIR.pending_call_ids(corrected)

      correction = failed.detail["message"]
      assert correction =~ field
      assert correction =~ ~s("action":"explore")
      refute correction =~ ~s("action":"execute")
    end
  end

  @tag :r05_explore_contract
  test "execute 带 explore_request 被具体纠错后可修复" do
    bad =
      judgment_call("judgment_decision", %{
        "action" => "execute",
        "capability" => "plot_outline",
        "dialogue_goal" => "规划大纲",
        "explore_request" => %{"tool" => "chapter_read", "query" => "第01章"}
      })

    good =
      judgment_call("judgment_decision", %{
        "action" => "execute",
        "capability" => "plot_outline",
        "dialogue_goal" => "规划大纲"
      })

    opts = [capabilities: ["plot_outline"]]

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("作者要求。", [bad]), judgment_response("作者要求。", [good])]),
               %{},
               judgment_input(opts)
             )

    assert judgment.action == "execute"
    assert judgment.capability == "plot_outline"
    assert judgment.dialogue_goal == "规划大纲"
    assert judgment.provider_call_count == 2

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, corrected}
    correction = List.last(validation_blocks(corrected)).detail["message"]
    assert correction =~ ~s("action":"execute")
    assert correction =~ "explore_request"
  end

  test "工具参数 schema 错误带具体字段指引，一次纠错后可修复" do
    bad =
      judgment_call("report_capability_gap", %{
        "dialogue_goal" => "改已有角色身份",
        "missing_effect" => "无法修改已有角色主档案身份",
        "capability" => nil
      })

    good =
      judgment_call("report_capability_gap", %{
        "dialogue_goal" => "改已有角色身份",
        "missing_effect" => "无法修改已有角色主档案身份"
      })

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("说明缺口。", [bad]), judgment_response("说明缺口。", [good])]),
               %{},
               judgment_input()
             )

    assert judgment.action == "capability_gap"

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, corrected}
    correction = List.last(validation_blocks(corrected)).detail["message"]
    assert correction =~ "工具参数未通过 schema 校验"
    assert correction =~ "report_capability_gap 允许字段：alternative_operation_refs、"
    assert correction =~ "dialogue_goal、missing_effect"
    assert correction =~ "上次未允许字段：capability"
  end

  test "判断规则区分质量证据、已发布未答问题、多意图与来源探索" do
    content = first_text(JudgmentProtocol.request_for_production(judgment_input()))

    assert content =~ "统计只证明进度与可核对状态"
    assert content =~ "不能单凭章状态或“已保存/无待采纳候选”断言叙事完成、质量或无矛盾"
    assert content =~ "禁止用“-”“—”“…”或仅标点/空白的占位内容作为最终答复"
    assert content =~ "系统已发布的问题尚未收到作者回答/选择时，不得推进依赖该裁决的候选或版本"
    assert content =~ "未通过校验、尚未发布的工具响应不代表已经向作者提问"
    assert content =~ "不得把未回答当默认选择"
    assert content =~ "多意图请求"
    assert content =~ "先回答版本/事实问题"
    assert content =~ "来源探索优先 prose_search/chapter_read 查正文原文"

    assert String.split(content, "系统已发布的问题尚未收到作者回答/选择时，不得推进依赖该裁决的候选或版本")
           |> length() == 2

    assert String.split(content, "统计只证明进度与可核对状态") |> length() == 2
  end

  test "M03：仅 '-'/标点占位内容视为空回复，纠错后可修复；仍空则诚实拒绝" do
    dash =
      judgment_response("-", [])
      |> response_with_execution_refs("m03-first")

    good =
      judgment_response("已覆盖 1–12000/34357；未读部分 12001–34357，结论仅限已读部分，下一步继续读取末页。", [])
      |> response_with_execution_refs("m03-good")

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([dash, good]), %{}, judgment_input())

    assert judgment.narrative =~ "已覆盖"

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, corrected}
    correction = validation_text(List.last(corrected.messages))
    assert correction =~ "judgment_narrative_required"

    assert {:error, {:judgment_protocol_violation, :judgment_narrative_required}, _state} =
             JudgmentProtocol.request_judgment(
               execution([dash, response_with_execution_refs(dash, "m03-last")]),
               %{},
               judgment_input()
             )
  end

  test "M06：ask_author 参数错误重试为合法 ask_author 仍允许（不误伤澄清）" do
    malformed_ask =
      judgment_call("ask_author", %{
        "question" => "要改哪一份候选？",
        "options" => [],
        "recommended" => "x"
      })

    valid_ask = judgment_call("ask_author", %{"question" => "要改哪一份候选的第二段？", "options" => []})

    assert {:ok, %{action: "await_author", provider_call_count: 2}} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("", [malformed_ask]),
                 judgment_response("", [valid_ask])
               ]),
               %{},
               judgment_input()
             )
  end

  test "content 中的伪工具调用按真实传输违规拒收，纠正后绑定合法原文" do
    markup =
      judgment_response(
        "<tool_call>\n<function=chapter_read>\n<parameter=query>第02章：井底回声</parameter>\n</function>\n</tool_call>",
        []
      )
      |> response_with_execution_refs("xml-first")

    good =
      judgment_response("第 2 章「第02章：井底回声」已写完：COMPLETED，1/1 场，正文 62 字符。", [])
      |> response_with_execution_refs("xml-good")

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([markup, good]), %{}, judgment_input())

    assert judgment.narrative =~ "已写完"

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, corrected}
    feedback = validation_text(List.last(corrected.messages))
    assert feedback =~ "tool_call_in_content"
    assert feedback =~ "tool_calls"
    assert feedback =~ "judgment_decision.explore"
    refute feedback =~ "judgment_narrative_required"
    assert judgment.narrative_source.provider_call_ref == "xml-good"

    assert {:error, {:judgment_protocol_violation, :tool_call_in_content}, _state} =
             JudgmentProtocol.request_judgment(
               execution([markup, response_with_execution_refs(markup, "xml-last")]),
               %{},
               judgment_input()
             )
  end

  test "探索不可用时只接受模型纠正后的普通回复，不从错误工具响应提取正文" do
    explore =
      judgment_call("judgment_decision", %{
        "action" => "explore",
        "explore_request" => %{"tool" => "chapter_read", "query" => "第01章"}
      })

    conclusion = "已读到 1–30000/34357；本轮探索预算已用尽，未读末页不纳入结论。"
    invalid = judgment_response("", [explore], "unavailable")
    corrected = judgment_response(conclusion, [], "corrected-reply")

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([invalid, corrected]),
               %{},
               judgment_input(explore: false)
             )

    assert judgment.action == "reply"
    assert judgment.narrative == conclusion
    assert judgment.narrative_source.provider_call_ref == "corrected-reply"
    assert judgment.provider_call_count == 2

    assert {:error, {:judgment_protocol_violation, :exploration_not_available}, exhausted} =
             JudgmentProtocol.request_judgment(
               execution([invalid]),
               %{},
               judgment_input(explore: false)
             )

    assert exhausted.provider_call_count == 2

    conflict = judgment_response(conclusion, [explore])

    assert {:error, {:judgment_protocol_violation, :author_narrative_content_conflict}, failed} =
             JudgmentProtocol.request_judgment(
               execution([conflict]),
               %{},
               judgment_input(explore: false)
             )

    assert failed.provider_call_count == 2
  end

  test "task-36：伪工具文本反复出现时有界重试（不无限循环）" do
    pseudo =
      judgment_response(
        "<tool_call>\n<function=chapter_read>\n<parameter=query>第01章</parameter>\n</function>\n</tool_call>",
        []
      )
      |> response_with_execution_refs("pseudo-first")

    assert {:error, {:judgment_protocol_violation, :tool_call_in_content}, _state} =
             JudgmentProtocol.request_judgment(
               execution([pseudo, response_with_execution_refs(pseudo, "pseudo-last")]),
               %{},
               judgment_input()
             )

    # 与其他结构错误共用两次窗口，末次拒绝后不再追加调用。
    assert_receive {:provider_request, _}
    assert_receive {:provider_request, _}
    refute_receive {:provider_request, _}, 10
  end

  test "模型选择方向提案时协议保留通过结构校验的决定" do
    directions =
      judgment_call("propose_creative_directions", %{
        "candidate_directions" => [%{"title" => "方向一", "pitch" => "走向"}]
      })

    protocol_input =
      judgment_input()
      |> Map.put(:author_text, "先别动笔，给我两三个接下来可写的方向。")

    assert {:ok, %{action: "creative_directions"}} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("给出方向。", [directions])]),
               %{},
               protocol_input
             )
  end

  test "task-36 prompt：索引直答、只聊零物化与禁止伪工具文本" do
    content = first_text(JudgmentProtocol.request_for_production(judgment_input()))

    assert content =~ "实际已读目录/统计足够回答章数、字数或是否已有正文时直接 reply"
    assert content =~ "未提供的目录/统计先 archive_read"
    assert content =~ "作者只要分析、比较或讨论时，给出讨论本身的内容和依据"
    assert content =~ "工具调用必须使用原生 tool_calls"

    assert String.split(content, "实际已读目录/统计足够回答章数、字数或是否已有正文时直接 reply")
           |> length() == 2
  end

  test "task-36 收口：分析型已有充分事实时直接 reply；质量判断才允许 explore" do
    content = first_text(JudgmentProtocol.request_for_production(judgment_input()))

    assert content =~ "分析/讨论类任务且系统已有充分事实"
    assert content =~ "直接 reply，"
    assert content =~ "不要为形式 explore 正文"
    assert content =~ "只有质量/矛盾/覆盖结论确实需要正文时才 chapter_read/archive_read"
    assert String.split(content, "分析/讨论类任务且系统已有充分事实") |> length() == 2

    analysis_input =
      judgment_input()
      |> Map.put(:author_text, "先别动笔，我们聊聊主角陈九斤的性格弧线该怎么走。")

    # 分析任务：直接 reply 合法（不物化、不强制 explore）
    assert {:ok, %{action: "reply"}} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("基于第一章已采纳事实：陈九斤的性格弧线可以从数灯/不接纸/不能回头三个动作谈起。", [])
               ]),
               %{},
               analysis_input
             )

    # 质量/矛盾判断需要正文：explore 仍合法
    quality_input =
      analysis_input
      |> Map.put(:author_text, "第二章正文质量如何？有没有前后矛盾？")
      |> Map.update!(:options, &Keyword.merge(&1, explore: true, explore_tools: ["chapter_read"]))

    quality_explore =
      judgment_call("judgment_decision", %{
        "action" => "explore",
        "explore_request" => %{"tool" => "chapter_read", "query" => "第02章：井底回声"}
      })

    assert {:ok, %{action: "explore"}} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("", [quality_explore])]),
               %{},
               quality_input
             )
  end

  test "B28 CP1：判断规则明确章基线、局部取证与缺章目标澄清" do
    content = first_text(JudgmentProtocol.request_for_production(judgment_input()))

    assert content =~ "章正文修订绑定同一作品的真实章身份和当前完整已采纳基线"
    assert content =~ "按判断工具契约"
    assert content =~ "都先 chapter_read，再选择真实观察的片段"
    assert content =~ "覆盖完整或读取完整不等于整章授权"
    assert content =~ "不得以单个 artifact 冒充整章"
    assert content =~ "不得退化成首稿或续写"
    assert content =~ "缺章目标或同名章歧义时"
    assert content =~ "按页面章序与章名"
    assert content =~ "禁止猜同名或跨作品对象"
  end

  test "B33 §CP1 反例2：只解释章节编号的 reply 不再被词法强制维护能力（正例仍 execute）" do
    author = "这本书的章节编号为什么采用全书连续编号？只解释，不要修改。"
    explanation = "当前采用全书连续编号：跨卷连续累加，避免每卷重置后作者与读者引用歧义。"

    prompt_input =
      judgment_input(capabilities: ["maintain_chapter_structure", "plot_outline"])
      |> Map.put(:author_text, author)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response(explanation, [])]),
               %{},
               prompt_input
             )

    assert judgment.action == "reply"
    assert judgment.narrative == explanation
    assert judgment.candidate_directions == []
    assert judgment.provider_call_count == 1
    assert judgment.narrative_source.source_type == "provider_output"

    assert_receive {:provider_request, %{messages: messages}}

    refute Enum.any?(
             messages,
             &String.contains?(message_text(&1), "maintenance_capability_required")
           )

    refute_receive {:provider_request, _}, 10

    # 正例：作者确实要求重编号时仍走既有维护能力与目标检查。
    positive_input = Map.put(prompt_input, :author_text, "把第2卷章节编号理顺，内容不要动")

    assert {:ok, positive} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("章节结构维护", [maintenance_decision()])]),
               %{},
               positive_input
             )

    assert positive.action == "execute"
    assert positive.capability == "maintain_chapter_structure"
    assert positive.provider_call_count == 1
  end

  test "B30 CP1：判断 prompt 含维护能力目录与边界（不生成大纲/不新建章/不改正文）" do
    content =
      JudgmentProtocol.request_for_production(
        judgment_input(capabilities: ["maintain_chapter_structure"])
      )
      |> first_text()

    assert content =~ "maintain_chapter_structure"
    assert content =~ "只维护既有章结构"
    assert content =~ "不生成大纲"
    assert content =~ "章节结构维护"
    assert content =~ "不得回退为 reply/plot_outline/prose_writing"
  end

  defp maintenance_decision do
    judgment_call("judgment_decision", %{
      "action" => "execute",
      "capability" => "maintain_chapter_structure",
      "dialogue_goal" => "把第2卷章节编号理顺，内容不要动",
      "change_plan" => %{
        "operation" => "renumber_chapters",
        "volume_ref" => "volume:22222222-2222-2222-2222-222222222222",
        "mode" => "dense"
      }
    })
  end

  test "B29 CP1：角色修订定义与真实详情绑定规则固定，默认不供应角色目录或正文" do
    request =
      judgment_input(capabilities: ["revise_character_profile", "character_design"])
      |> JudgmentProtocol.request_for_production()

    content = first_text(request)
    scope = NovelTest.TestProviderPrompt.scope_content(request)

    refute Map.has_key?(scope["facts"], "characters")

    assert scope["operation"]["available_operations"] == ["revise_character_profile"]
    refute Enum.any?(request.tools, &(&1.name == "character_design"))

    refute content =~ "character:11111111-1111-1111-1111-111111111111"
    refute content =~ "灯楼查账人"
    assert content =~ "revise_character_profile"
    assert content =~ "目录只供发现与消歧"
    assert content =~ "不授予未读详情的修改资格"
    assert content =~ "不新建角色、不写正文、不冒充角色演化记忆"
    assert content =~ "不得回退 reply/character_evolution/character_design"
    assert content =~ "设计/创建新主角"
  end

  test "B33 §CP1 反例3：讨论角色主角设定的 reply 不被词法强制为修订能力" do
    author = "讨论一下把陆晨指定为主角是否合理，先不要生成候选。"

    prompt_input =
      judgment_input(
        capabilities: ["revise_character_profile", "character_evolution", "character_design"]
      )
      |> Map.put(:author_text, author)

    reply = "是否设陆晨为主角取决于你希望承载的主线；可以先讨论他的动机与代价，本轮不改主档案，也不生成候选。"

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response(reply, [])]),
               %{},
               prompt_input
             )

    assert judgment.action == "reply"
    assert judgment.narrative == reply
    assert judgment.candidate_directions == []
    assert judgment.provider_call_count == 1

    assert_receive {:provider_request, %{messages: messages}}

    refute Enum.any?(
             messages,
             &String.contains?(message_text(&1), "character_profile_capability_required")
           )

    refute_receive {:provider_request, _}, 10

    # 真实可见详情、当前指纹与隐藏观察的修订资格在 B33CP1ContextHygieneTest 独立验证。
  end

  test "B29 守卫允许无身份变更的跨能力计划，不把主角状态误当叙事身份" do
    author = "先读完第01章正文，再调整章节大纲，最后更新主角当前状态"
    input = judgment_input()
    run = Keyword.fetch!(input.options, :plan_run)

    {:ok, run} =
      run
      |> Map.from_struct()
      |> Map.delete(:policy)
      |> Map.put(:authority_scope, %{
        production_write: false,
        allowed_tools: ~w(plot_outline character_evolution)
      })
      |> AgentRun.new()

    prompt_input = judgment_input(plan_run: run) |> Map.put(:author_text, author)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("", [
                   judgment_call("agent_plan_draft", %{
                     "plan" => %{
                       "steps" => [
                         %{
                           "step_id" => "read",
                           "kind" => "explore",
                           "description" => "核对正文",
                           "success_criteria" => ["已有正文依据"],
                           "target_tool_ref" => "chapter_read",
                           "exploration_query" => "第01章"
                         },
                         %{
                           "step_id" => "outline",
                           "kind" => "act",
                           "description" => "调整大纲",
                           "success_criteria" => ["大纲候选"],
                           "target_tool_ref" => "plot_outline"
                         },
                         %{
                           "step_id" => "state",
                           "kind" => "act",
                           "description" => "更新人物状态",
                           "success_criteria" => ["状态候选"],
                           "target_tool_ref" => "character_evolution"
                         }
                       ]
                     },
                     "author_reasoning" => "先核对正文，再调整大纲与主角当前状态。",
                     "reason_codes" => ["planned"],
                     "confidence" => 0.9
                   })
                 ])
               ]),
               %{},
               prompt_input
             )

    assert judgment.action == "plan"
    assert judgment.provider_call_count == 1
    assert_receive {:provider_request, _}
    refute_receive {:provider_request, _}, 10
  end

  test "B33 §CP1：明确写章请求由模型判断；APP 不再用词法改写模型 reply" do
    author = "第02章：旧服务器里的残诀的正文还没写，帮我写出来吧。"
    reply = "第02章还没有正文。我可以按现有章计划直接生成首稿；需要先确认是否沿用当前大纲。"

    prompt_input =
      judgment_input(
        capabilities: ["prose_writing", "character_design", "revise_adopted_content"]
      )
      |> Map.put(:author_text, author)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response(reply, [])]),
               %{},
               prompt_input
             )

    assert judgment.action == "reply"
    assert judgment.narrative == reply
    assert judgment.candidate_directions == []
    assert judgment.provider_call_count == 1
    refute Map.has_key?(judgment, :wrong_route)
    refute Map.has_key?(judgment, :wrong_route_correction_attempted)

    assert_receive {:provider_request, %{messages: messages}}

    refute Enum.any?(
             messages,
             &String.contains?(message_text(&1), "action_intent_requires_execute")
           )

    refute_receive {:provider_request, _}, 10
  end

  test "B33 §CP1 反例1：条件性错别字修订的“无需修改” reply 不被动作意图纠错" do
    author = "帮我修改第3章正文中的错别字；如果没有错别字，就告诉我无需修改。"
    reply = "我核对了第03章当前采纳正文，没有发现错别字；本轮无需修改，也未生成候选。"

    prompt_input =
      judgment_input(capabilities: ["revise_adopted_content"])
      |> Map.put(:author_text, author)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response(reply, [])]),
               %{},
               prompt_input
             )

    assert judgment.action == "reply"
    assert judgment.narrative == reply
    assert judgment.candidate_directions == []
    assert judgment.provider_call_count == 1
    assert judgment.narrative_source.source_type == "provider_output"

    assert_receive {:provider_request, %{messages: messages}}

    refute Enum.any?(
             messages,
             &String.contains?(message_text(&1), "action_intent_requires_execute")
           )

    refute_receive {:provider_request, _}, 10
  end

  test "B33 §CP1：明确写章但模型给方向候选时不再触发 APP fallback 澄清" do
    author = "第09章：伪仙直播夜的正文还没写，帮我写出来吧。"

    directions =
      judgment_response("先给方向", [
        judgment_call("propose_creative_directions", %{
          "candidate_directions" => [
            %{"title" => "直播开场", "pitch" => "从公司叙事切入"},
            %{"title" => "断网余波", "pitch" => "先写事故余波"}
          ]
        })
      ])

    prompt_input =
      judgment_input(capabilities: ["prose_writing"]) |> Map.put(:author_text, author)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(execution([directions]), %{}, prompt_input)

    assert judgment.action == "creative_directions"
    assert judgment.provider_call_count == 1
    assert is_nil(judgment.question)
    assert judgment.narrative_source.source_type == "provider_output"
    refute Map.has_key?(judgment, :wrong_route)
  end

  test "B33 CP2：合法讨论/查询不触发动作纠错" do
    discussion = "老沈适合当主角吗？只讨论，不要改作品设定。"

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("可以。先看老沈当前的身份和已有弧光，再讨论他适不适合主角。", [])
               ]),
               %{},
               judgment_input() |> Map.put(:author_text, discussion)
             )

    assert judgment.action == "reply"
    assert judgment.provider_call_count == 1

    query = "第二章写完了吗？"

    assert {:ok, query_judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("已按章节索引回答：还没有，当前只有第01章有正文。", [])]),
               %{},
               judgment_input() |> Map.put(:author_text, query)
             )

    assert query_judgment.action == "reply"
    assert query_judgment.provider_call_count == 1
  end

  test "B33 CP2：explore 是允许的取证中间动作（不立即纠错）" do
    author = "第02章：旧服务器里的残诀的正文还没写，帮我写出来吧。"

    prompt_input =
      judgment_input(
        capabilities: ["prose_writing"],
        explore: true,
        explore_tools: ["chapter_read"]
      )

    prompt_input = Map.put(prompt_input, :author_text, author)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("", [
                   judgment_call("judgment_decision", %{
                     "action" => "explore",
                     "explore_request" => %{"tool" => "chapter_read", "query" => "第02章"}
                   })
                 ])
               ]),
               %{},
               prompt_input
             )

    assert judgment.action == "explore"
    assert judgment.provider_call_count == 1
  end

  test "B35 CP3/task-94：首答带候选 payload 字段 → 字段级纠错，二次合法 execute revise_adopted_content 通过" do
    author = "把第03章：黑市调频师的正文第一段改得更紧张，只改这一段，其他段落别动。"

    prompt_input =
      judgment_input(
        capabilities: ["prose_writing", "revise_adopted_content"],
        adopted_content_targets: %{"as_chapter_three" => ["revise_adopted_content"]}
      )
      |> Map.put(:author_text, author)

    bad =
      judgment_call("judgment_decision", %{
        "action" => "execute",
        "capability" => "revise_adopted_content",
        "dialogue_goal" => author,
        "target_chapter_ref" => "chapter:real03",
        "modification_scope" => "target_segments"
      })

    good =
      judgment_call("judgment_decision", %{
        "action" => "execute",
        "capability" => "revise_adopted_content",
        "adopted_content_ref" => "as_chapter_three",
        "dialogue_goal" => author
      })

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("章级修订", [bad]),
                 judgment_response("按作者指定的第一段范围修订", [good])
               ]),
               %{},
               prompt_input
             )

    assert judgment.action == "execute"
    assert judgment.capability == "revise_adopted_content"
    assert judgment.adopted_content_ref == "as_chapter_three"

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, corrected}

    correction =
      corrected.messages
      |> List.last()
      |> Map.fetch!(:blocks)
      |> Enum.find(&(&1.type == "validation_result"))
      |> Map.fetch!(:detail)
      |> Map.fetch!("message")

    assert correction =~ "未允许字段："
    assert correction =~ "target_chapter_ref"
    assert correction =~ "内容修订的 execute 必须用 adopted_content_ref"
    assert correction =~ "章级修订以 modification_scope 表达范围"
    assert correction =~ "不填 target_chapter_ref"
    refute correction =~ "不要填 target_chapter_ref/modification_scope"
    refute correction =~ ~s("modification_scope":"whole_chapter")
    assert judgment.modification_scope == nil
  end

  test "B33 §CP1：工具参数结构错误仍一次纠错；纠错后普通回复由模型决定" do
    author = "把第03章：黑市调频师的正文第一段改得更紧张，只改这一段，其他段落别动。"

    prompt_input =
      judgment_input(
        capabilities: ["prose_writing", "revise_adopted_content"],
        adopted_content_targets: %{"as_chapter_three" => ["revise_adopted_content"]}
      )
      |> Map.put(:author_text, author)

    bad =
      judgment_call("judgment_decision", %{
        "action" => "execute",
        "capability" => "revise_adopted_content",
        "dialogue_goal" => author,
        "target_chapter_ref" => "chapter:real03",
        "modification_scope" => "target_segments"
      })

    reply = "这段我按章级修订来说明：先确认目标段；本轮先不改，等你确认。"

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("章级修订", [bad]), judgment_response(reply, [])]),
               %{},
               prompt_input
             )

    assert judgment.action == "reply"
    assert judgment.narrative == reply
    assert judgment.provider_call_count == 2
    refute Map.has_key?(judgment, :wrong_route_correction_attempted)

    assert_receive {:provider_request, _first}
    assert_receive {:provider_request, corrected}
    correction = validation_text(List.last(corrected.messages))
    assert correction =~ "未允许字段："
    assert correction =~ "target_chapter_ref"
    assert correction =~ "modification_scope"
  end

  # ---------------- B33 §CP2：语义责任矩阵（整改后正式回归） ----------------

  defp assert_app_does_not_force_operation(author, reply_text) do
    prompt_input = judgment_input() |> Map.put(:author_text, author)

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response(reply_text, [])]),
               %{},
               prompt_input
             )

    assert judgment.action == "reply"
    assert judgment.narrative == reply_text
    assert judgment.candidate_directions == []
    assert judgment.provider_call_count == 1

    assert_receive {:provider_request, %{messages: messages}}
    refute Enum.any?(messages, &String.contains?(message_text(&1), "capability_required"))

    refute Enum.any?(
             messages,
             &String.contains?(message_text(&1), "action_intent_requires_execute")
           )

    refute Map.has_key?(judgment, :wrong_route)
    refute_receive {:provider_request, _}, 10
  end

  test "B33 §CP2 矩阵：条件/否定/讨论/解释类自然输入不再被 APP 词法强制执行" do
    cases = [
      {"帮我看看第3章有没有错别字，没有就回我不需要改。", "第03章当前正文已核对，没有发现错别字，本轮无需修改。"},
      {"如果第03章没有错别字，就告诉我不需要改；有错别字再修正。", "本轮先核对第03章正文：没有错别字，无需修改。"},
      {"讲讲这本书为什么采用全书连续编号，别动结构。", "全书连续编号让跨卷引用保持稳定，并避免每卷重置后的引用歧义。"},
      {"聊聊陆晨当主角合不合适，先别出候选。", "陆晨当前的动机线还偏薄，是否设为主角取决于后续主线安排。"},
      {"先别改第03章的错别字，我们讨论一下有没有必要。", "先不改；是否有必要取决于错别字对阅读的影响。"},
      {"这一章的正文还有哪些不足？只分析。", "从节奏看，中段冲突推进偏慢，但这是分析，不是修改。"}
    ]

    Enum.each(cases, fn {author, reply} -> assert_app_does_not_force_operation(author, reply) end)
  end

  test "B33 §CP2 矩阵：对照正例仍按能力执行（写章/设计角色/修订/重编号）" do
    # 普通正文正例已由真实 AgentRun native prose 纵切面覆盖，不再走 execute。

    design_input =
      judgment_input(capabilities: ["character_design"])
      |> Map.put(:author_text, "帮我设计一个配角。")
      |> Map.update!(:options, fn opts ->
        Keyword.update!(opts, :plan_run, fn run ->
          put_in(run.authority_scope.allowed_tools, ["judgment", "character_design"])
        end)
      end)

    items = [%{item_id: "new-support", title: "配角", body: "守桥人。", narrative_role: "SUPPORTING"}]

    assert {:ok, design} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("", [judgment_call("character_design", %{items: items})])
               ]),
               %{},
               design_input
             )

    assert design.action == "submit_candidate"
    assert design.capability == "character_design"

    assert design.native_candidate.provider_result.tool_calls |> hd() |> Map.fetch!(:arguments) ==
             %{items: items}

    revise_input =
      judgment_input(
        capabilities: ["revise_adopted_content"],
        adopted_content_targets: %{"as_chapter_three" => ["revise_adopted_content"]}
      )
      |> Map.put(:author_text, "把第03章第一段改得更紧张，只改这一段。")

    assert {:ok, revise} =
             JudgmentProtocol.request_judgment(
               execution([
                 judgment_response("局部修订", [
                   judgment_call("judgment_decision", %{
                     "action" => "execute",
                     "capability" => "revise_adopted_content",
                     "adopted_content_ref" => "as_chapter_three",
                     "dialogue_goal" => "只改第一段，其余保持原样"
                   })
                 ])
               ]),
               %{},
               revise_input
             )

    assert revise.action == "execute"
    assert revise.capability == "revise_adopted_content"
    assert revise.adopted_content_ref == "as_chapter_three"

    renumber_input =
      judgment_input(capabilities: ["maintain_chapter_structure"])
      |> Map.put(:author_text, "把第2卷章节编号理顺，内容不要动")

    assert {:ok, renumber} =
             JudgmentProtocol.request_judgment(
               execution([judgment_response("章节结构维护", [maintenance_decision()])]),
               %{},
               renumber_input
             )

    assert renumber.action == "execute"
    assert renumber.capability == "maintain_chapter_structure"
  end

  test "B33 §CP2：reply 的 narrative 仍绑定真实 provider 字节，无 APP 代写澄清" do
    author = "讨论一下把陆晨指定为主角是否合理，先不要生成候选。"
    text = "讨论结论：陆晨当前弧光不足以支撑主角位，需要补动机线。"
    result = judgment_response(text, [])

    assert {:ok, judgment} =
             JudgmentProtocol.request_judgment(
               execution([result]),
               %{},
               judgment_input() |> Map.put(:author_text, author)
             )

    assert judgment.narrative == text

    assert_bound_narrative(judgment.narrative_source, text, result.provider_output)

    refute judgment.narrative_source.source_type =~ "application"
  end

  describe "R08：语义解释与客观协议校验分工" do
    @tag :r08
    test "被引用的讨论词不替代模型已经给出的合法方向决定" do
      response =
        judgment_response("提供一种可讨论的情节走向。", [
          judgment_call("propose_creative_directions", %{
            "candidate_directions" => [%{"title" => "归途", "pitch" => "在返乡途中重新选择归属"}]
          })
        ])

      # 只证明协议不会因标题中的词语再分类，不以替身证明模型理解了意图。
      for author <- ["以《只聊》为题，给我一种情节走向。", "以《归途》为题，给我一种情节走向。"] do
        assert {:ok, judgment} =
                 JudgmentProtocol.request_judgment(
                   execution([response]),
                   %{},
                   judgment_input() |> Map.put(:author_text, author)
                 )

        assert judgment.action == "creative_directions"
        assert judgment.provider_call_count == 1
        assert judgment.narrative == "提供一种可讨论的情节走向。"
        assert_receive {:provider_request, _request}
        refute_receive {:provider_request, _}, 10
      end
    end

    @tag :r08
    test "过去指代不强制替代需要作者裁决的问题" do
      response =
        judgment_response("", [
          judgment_call("ask_author", %{
            "question" => "这次希望保留哪一条路线？",
            "options" => []
          })
        ])

      protocol_input =
        judgment_input(explore: true, explore_tools: ["chapter_read", "prose_search"])
        |> Map.put(:author_text, "之前两个方案都已讲清，请先问我这次希望保留哪一个。")

      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(execution([response]), %{}, protocol_input)

      assert judgment.action == "await_author"
      assert judgment.question == "这次希望保留哪一条路线？"
      assert judgment.provider_call_count == 1
      assert_receive {:provider_request, _request}
      refute_receive {:provider_request, _}, 10
    end

    @tag :r08
    test "未发布的非法 ask 响应不产生作者未答事实，原窗口内可纠正为合法执行" do
      malformed_ask =
        judgment_call("ask_author", %{
          "question" => "要处理哪一份候选？",
          "options" => [],
          "recommended" => "as_r08_target"
        })

      corrected =
        execute_call(%{
          "capability" => "revise_pending_artifact",
          "pending_artifact_ref" => "as_r08_target"
        })

      protocol_input =
        judgment_input(
          capabilities: ["revise_pending_artifact"],
          pending_artifact_targets: %{"as_r08_target" => ["revise_pending_artifact"]}
        )
        |> Map.put(:author_text, "请修订已明确的这份候选。")

      assert {:ok, judgment} =
               JudgmentProtocol.request_judgment(
                 execution([
                   judgment_response("", [malformed_ask]),
                   judgment_response("按作者要求修改。", [corrected])
                 ]),
                 %{},
                 protocol_input
               )

      assert judgment.action == "execute"
      assert judgment.capability == "revise_pending_artifact"
      assert judgment.pending_artifact_ref == "as_r08_target"
      assert judgment.provider_call_count == 2
      assert_receive {:provider_request, _first}
      assert_receive {:provider_request, retry}
      refute validation_text(List.last(retry.messages)) =~ "上一轮已向作者提问"
      refute_receive {:provider_request, _}, 10
    end
  end

  # B71：判断请求直接消费 canonical IR；不再保留旧 prompt/prompt_ir 旁路。
  describe "B71：IR 生产探针" do
    test "IR 判断请求的角色候选工具受真实运行权限约束" do
      prompt =
        judgment_input(capabilities: ["character_design"])
        |> JudgmentProtocol.request_for_production()

      refute Enum.any?(prompt.tools, &(&1.name == "character_design"))
    end
  end

  defp message_text(%{blocks: _blocks} = message),
    do: NovelApplication.TestAgenticLoopFixtures.message_text(message)

  # 判断规则在 canonical system instructions，应用数据在 native Scope：
  # 文本断言必须读与 provider 同源的完整投影视图，而不是只看第一条消息。
  defp first_text(ir), do: NovelTest.TestProviderPrompt.text(ir)

  # 协议纠错事实沿 tool 或 application_notice 的 validation_result 保留；
  # 两种形态都从实际请求消息读取，不合成内容。
  defp validation_text(message) do
    validation =
      for block <- Map.get(message, :blocks, []),
          Map.get(block, :type) == "validation_result",
          into: "",
          do: Jason.encode!(block)

    message_text(message) <> validation
  end
end

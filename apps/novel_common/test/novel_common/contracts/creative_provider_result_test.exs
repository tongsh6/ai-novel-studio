defmodule NovelCommon.Contracts.CreativeProviderResultTest do
  use ExUnit.Case, async: true

  alias NovelCommon.Contracts.{
    AuthoringTask,
    CreativeProviderResult,
    CreativeRequest,
    ToolOutputContract
  }

  alias NovelCommon.RequestIR

  @tool "submit_tentative_artifact"
  @body " \r\n旧灯楼的每一层都有一册独立账簿。\n\t"
  @title " 灯楼账簿 "
  @rationale " 设定候选，供作者审阅。\n"

  test "候选接收独立于专业角色请求构造，保留已绑定任务的内容和实际来源" do
    task = task()
    request = request(task)
    actual = main_request(task)
    result = response()

    assert %CreativeProviderResult{
             status: :ok,
             provider_call_ref: "pcall-main-candidate",
             items: [item],
             companion_artifacts: [],
             self_report: %{used_context_refs: ["work:world-one"]}
           } = CreativeProviderResult.from_native_response(result, request, actual)

    assert item.item_id == "candidate-one"
    assert item.title == @title
    assert item.body == @body
    assert item.rationale == @rationale
    assert item.provider_call_ref == "pcall-main-candidate"
    assert actual.system.instructions == "统一创作 Agent，持续理解作者目标。"
  end

  test "不能从未开放工具、错误工具、多个候选调用或附加正文接收候选" do
    task = task()
    request = request(task)
    actual = main_request(task)
    result = response()
    [call] = result.tool_calls

    for {bad, ir} <- [
          {result, %{actual | tools: []}},
          {result, %{actual | projection: Map.put(actual.projection, :tool_choice, "none")}},
          {%{result | tool_calls: [%{call | name: "ask_author"}]}, actual},
          {%{result | tool_calls: [call, %{call | id: "second-call"}]}, actual},
          {%{result | content: " "}, actual},
          {%{result | content: "已为你保存。"}, actual}
        ] do
      assert %CreativeProviderResult{status: :error, items: [], companion_artifacts: []} =
               CreativeProviderResult.from_native_response(bad, request, ir)
    end
  end

  test "候选字段和真实材料资格独立校验，不能因内容错误隐藏越界来源" do
    task = task()
    request = request(task)
    actual = main_request(task)
    result = response()

    bad =
      result
      |> put_in([:tool_calls, Access.at(0), :arguments, :items, Access.at(0), :body], "")
      |> put_in([:tool_calls, Access.at(0), :arguments, :self_report, :used_context_refs], [
        "author-turn",
        "work:unread"
      ])

    assert %CreativeProviderResult{status: :error, items: [], errors: errors} =
             CreativeProviderResult.from_native_response(bad, request, actual)

    assert Enum.any?(errors, &(&1.code == "used_context_refs_invalid"))
    assert Enum.any?(errors, &(&1.code != "used_context_refs_invalid"))
  end

  test "主 Agent 的 world_building 定义稳定，原始类型必须绑定实际任务" do
    task = task()
    request = request(task)
    tool = ToolOutputContract.world_creation_tool()
    actual = %{main_request(task) | tools: [tool]}
    [call] = response().tool_calls

    call = %{
      call
      | name: "world_building",
        arguments: Map.put(call.arguments, :artifact_type, "world_setting")
    }

    raw = %{response() | tool_calls: [call]}

    assert tool.name == "world_building"

    assert %CreativeProviderResult{status: :ok, items: [%{body: @body}]} =
             CreativeProviderResult.from_native_response(raw, request, actual)

    for type <- ["world_rule_seed", "unknown", nil] do
      bad = put_in(raw, [:tool_calls, Access.at(0), :arguments, :artifact_type], type)

      assert %CreativeProviderResult{status: :error, items: []} =
               CreativeProviderResult.from_native_response(bad, request, actual)
    end

    not_open = %{actual | tools: [tool], projection: %{tool_choice: "none"}}

    assert %CreativeProviderResult{status: :error} =
             CreativeProviderResult.from_native_response(raw, request, not_open)
  end

  test "真实发送的工具 schema 不接受本次候选时，绑定任务合法也不能通过" do
    task = task()
    request = request(task)
    actual = main_request(task)
    [tool] = actual.tools

    restricted = %{
      tool
      | input_schema: %{type: "object", properties: %{}, additionalProperties: false}
    }

    assert %CreativeProviderResult{status: :error, items: []} =
             CreativeProviderResult.from_native_response(response(), request, %{
               actual
               | tools: [restricted]
             })
  end

  test "五类世界创建共用稳定目录，三 wire 投影不随实际绑定产物变化" do
    alias NovelCommon.Contracts.ToolArgumentSchema
    alias NovelCommon.RequestIR.Projection

    tool = ToolOutputContract.world_creation_tool()
    [source] = response().tool_calls

    expected_types =
      ~w(world_setting foreshadowing_seed world_rule_seed style_rule_seed constraint_seed)

    assert tool.input_schema.properties.artifact_type.enum == expected_types

    for type <- ToolOutputContract.world_artifact_types() do
      task = put_in(task().output_contract.artifact_type, type)
      request = %{request(task) | artifact_type: type}
      actual = %{main_request(task) | tools: [tool]}
      args = Map.put(source.arguments, :artifact_type, Atom.to_string(type))
      raw = %{response() | tool_calls: [%{source | name: tool.name, arguments: args}]}

      assert ToolArgumentSchema.valid?(args, tool.input_schema)
      assert ToolArgumentSchema.valid?(args, RequestIR.json_value(tool.input_schema))

      assert %CreativeProviderResult{status: :ok, items: [%{body: @body}]} =
               CreativeProviderResult.from_native_response(raw, request, actual)

      assert {:ok, chat} = Projection.project(actual, "chat_completions")
      assert [%{function: %{name: "world_building", parameters: chat_schema}}] = chat.tools
      assert RequestIR.json_value(chat_schema) == RequestIR.json_value(tool.input_schema)

      assert {:ok, responses} = Projection.project(actual, "responses_api")
      assert [%{name: "world_building", parameters: response_schema}] = responses.tools
      assert RequestIR.json_value(response_schema) == RequestIR.json_value(tool.input_schema)

      assert {:ok, anthropic} = Projection.project(actual, "anthropic_messages")
      assert [%{name: "world_building", input_schema: anthropic_schema}] = anthropic.tools
      assert RequestIR.json_value(anthropic_schema) == RequestIR.json_value(tool.input_schema)
    end
  end

  test "宽目录不授予别的产物字段或伴随候选，原任务的业务效果必须是创建" do
    task = task()
    request = request(task)
    tool = ToolOutputContract.world_creation_tool()
    actual = %{main_request(task) | tools: [tool]}
    [source] = response().tool_calls
    args = Map.put(source.arguments, :artifact_type, "world_setting")
    raw = %{response() | tool_calls: [%{source | name: tool.name, arguments: args}]}

    other_shape =
      update_in(
        raw,
        [:tool_calls, Access.at(0), :arguments, :items, Access.at(0)],
        &Map.put(&1, :planned_reveal, %{kind: "chapter", seq: 2})
      )

    assert %CreativeProviderResult{status: :error, items: []} =
             CreativeProviderResult.from_native_response(other_shape, request, actual)

    companion =
      put_in(raw, [:tool_calls, Access.at(0), :arguments, :companion_artifacts], [
        %{item_id: "companion", artifact_type: "world_rule_seed", title: "规则", body: "候选"}
      ])

    assert %CreativeProviderResult{status: :error, items: []} =
             CreativeProviderResult.from_native_response(companion, request, actual)

    revision = %{request | task: %{task | kind: :revision, operation_effect: :revise_candidate}}

    assert %CreativeProviderResult{status: :error, items: []} =
             CreativeProviderResult.from_native_response(raw, revision, actual)
  end

  defp task do
    %AuthoringTask{
      kind: :world_building,
      author_goal: "设计世界设定候选",
      author_words: "设计一下灯楼的账簿制度，不保存。",
      scope: %{object_kind: :world_setting, refs: ["work:world-one"], coverage: :single},
      materials: [%{kind: :work, ref: "work:world-one", complete?: true}],
      operation_effect: :create_candidate,
      output_contract: %{kind: :json, artifact_type: :world_setting},
      source_refs: ["author-turn"]
    }
  end

  defp request(task) do
    %CreativeRequest{
      request_id: "candidate-reception",
      tool_name: "world_building",
      artifact_type: :world_setting,
      creative_brief: "设计世界设定候选",
      source_turn_ref: "author-turn",
      task: task
    }
  end

  defp main_request(task) do
    refs = [%{ref: "work:world-one"}]

    RequestIR.new(%{
      run: %{run_id: "main-run", work_id: "world-one"},
      system:
        RequestIR.system_envelope(instructions: "统一创作 Agent，持续理解作者目标。", run_role: "authoring"),
      messages: [
        RequestIR.message(:application_base, :application, [RequestIR.text_block("作品：雨港灯楼")], %{
          source_refs: refs,
          base_refs: refs
        }),
        RequestIR.message(:user, :author, [RequestIR.text_block(task.author_words)], %{
          source_refs: [%{ref: "author-turn"}]
        })
      ],
      tools: [
        %{
          name: @tool,
          description: "提出待采纳候选",
          input_schema: ToolOutputContract.creative_output_schema(:world_setting, task)
        }
      ],
      projection: %{tool_choice: "auto"},
      refs: %{base_refs: refs, observation_refs: [], used_refs: []}
    })
  end

  defp response do
    %{
      content: "",
      provider_call_ref: "pcall-main-candidate",
      tool_calls: [
        %{
          id: "candidate-call",
          name: @tool,
          arguments: %{
            items: [
              %{item_id: "candidate-one", title: @title, body: @body, rationale: @rationale}
            ],
            self_report: %{used_context_refs: ["work:world-one"]}
          }
        }
      ]
    }
  end
end

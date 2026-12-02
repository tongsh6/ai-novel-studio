defmodule NovelAgent.Provider.SliceVerifyWriterFaultScopeTest do
  # 故障开关是进程外的环境变量；本组必须等异步测试结束后串行执行并恢复原值。
  use ExUnit.Case, async: false

  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Test.Provider.SliceVerify
  alias NovelTest.TestRequestIR

  @timeout_env "SLICE_VERIFY_WRITER_TIMEOUT"
  @scoped_author "缩小范围重试：先只写当前章的第一个场景，500 字以内；写完就停。"
  @current_ref "turn:current-author-goal"
  @prose_scope %{
    authoring_task: %{author_goal: %{source_input_ref: @current_ref}},
    operation: %{
      capability: "prose_writing",
      artifact_type: "prose_fragment",
      creative_brief: "生成正文",
      context_text: "已有计划"
    }
  }

  setup do
    previous = System.get_env(@timeout_env)
    System.put_env(@timeout_env, "1")

    on_exit(fn ->
      if previous,
        do: System.put_env(@timeout_env, previous),
        else: System.delete_env(@timeout_env)
    end)

    :ok
  end

  test "恢复读取当前任务真实作者来源，派生简报没有复述缩小范围也能恢复" do
    assert {:error, %{type: :timeout}} =
             complete(native_prompt("submit_tentative_artifact", @prose_scope))

    current = TestRequestIR.author(@scoped_author, @current_ref)

    assert {:ok, _result} =
             complete(native_prompt("submit_tentative_artifact", @prose_scope, [], [current]))
  end

  test "历史正文不得让续行或质量工具误超时" do
    for {tool, scope} <- [
          {"agent_plan_revision",
           %{
             operation: %{
               profile_ref: "judgment_plan_v1",
               revision_reason: "当前正文未完成。"
             }
           }},
          {"report_quality_findings", %{operation: %{prose_text: "夜色落在城门上。"}}}
        ] do
      assert {:ok, _result} = complete(native_prompt(tool, scope, [@prose_scope]))
    end
  end

  test "后续角色创作只按最新 scope 判定，不受历史正文或正文内容字段污染" do
    current = %{
      operation: %{
        capability: "character_design",
        artifact_type: "character_seed",
        creative_brief: "设计一个配角",
        context_text: "既有正文记录 artifact_type：prose_fragment，只是背景。"
      }
    }

    assert {:ok, _result} =
             complete(native_prompt("submit_tentative_artifact", current, [@prose_scope]))
  end

  test "历史作者原话或派生简报不得冒充本次缩小范围授权" do
    old_retry =
      put_in(@prose_scope, [:authoring_task, :author_goal, :source_input_ref], "turn:old")

    old_author = TestRequestIR.author(@scoped_author, "turn:old")
    current = TestRequestIR.author("请写整章正文。", @current_ref)
    derived = put_in(@prose_scope, [:operation, :creative_brief], @scoped_author)

    for scope <- [@prose_scope, derived, Map.delete(derived, :authoring_task)] do
      assert {:error, %{type: :timeout}} =
               complete(
                 native_prompt("submit_tentative_artifact", scope, [old_retry], [
                   old_author,
                   current
                 ])
               )
    end
  end

  test "禁用工具或没有活动工具的 canonical 请求不走 legacy 故障判断" do
    prompt = native_prompt("submit_tentative_artifact", @prose_scope)
    assert {:ok, _result} = complete(%{prompt | projection: %{tool_choice: "none"}})
    assert {:ok, _result} = complete(%{prompt | tools: [], projection: %{tool_choice: nil}})
  end

  test "主 Agent 只在实际选择原生正文调用后模拟中断，旧作者缩小范围不解除本轮故障" do
    scope = %{
      goal: %{source_input_ref: @current_ref},
      operation: %{available_operations: ["prose_writing"]}
    }

    tools = Enum.map(["judgment_decision", "prose_writing"], &TestRequestIR.tool/1)

    prompt = fn current ->
      TestRequestIR.ir(
        [
          TestRequestIR.author(@scoped_author, "turn:history"),
          TestRequestIR.scope(scope),
          TestRequestIR.author(current, @current_ref)
        ],
        tools: tools,
        projection: %{tool_choice: "auto"}
      )
    end

    assert {:ok, reply} = complete(prompt.("先聊聊人物的选择，不写正文。"))
    refute Enum.any?(reply.tool_calls, &(&1["name"] == "prose_writing"))

    assert {:error, %{type: :timeout, details: %{observed_tool_call: identity}}} =
             complete(prompt.("请写一段正文草稿。"))

    assert %{id: id, name: "prose_writing"} = identity
    assert is_binary(id) and id != ""
    assert map_size(identity) == 2
    assert {:ok, recovered} = complete(prompt.(@scoped_author <> "请生成正文草稿。"))
    assert [%{"id" => recovered_id, "name" => "prose_writing"}] = recovered.tool_calls
    refute recovered_id == id
  end

  defp native_prompt(tool, scope, history \\ [], authors \\ []) do
    messages = authors ++ Enum.map(history ++ [scope], &TestRequestIR.scope/1)

    NovelTest.TestRequestIR.ir(
      messages,
      tools: [NovelTest.TestRequestIR.tool(tool)],
      projection: %{tool_choice: tool}
    )
  end

  defp complete(prompt), do: SliceVerify.complete(nil, nil, prompt, %InferenceParams{})

  test "真实缩小范围动作从本 run 上一目标解析唯一章号，缺少或冲突则询问" do
    scoped = @scoped_author <> "不要一次写完整章，等我确认后再继续下一个场景。"

    for {prior, owner, current, expected} <- [
          {"先写第01章正文草稿，再做质量复核。", "run", scoped, "judgment_decision"},
          {"先写第01章正文草稿。", "other", scoped, "ask_author"},
          {"先写第01章与第02章正文。", "run", scoped, "ask_author"},
          {"先写第01章正文。", "run", scoped <> "改为第02章。", "ask_author"}
        ] do
      messages =
        for {message, run_id} <- [
              {TestRequestIR.scope(%{goal: %{version: 1, source_input_ref: "parent"}}), owner},
              {TestRequestIR.author(prior, "parent"), owner},
              {TestRequestIR.author(current, @current_ref), "run"},
              {TestRequestIR.scope(%{goal: %{version: 2, source_input_ref: @current_ref}}), "run"}
            ] do
          Map.put(message, :canonical_ref, %{run_id: run_id})
        end

      prompt =
        TestRequestIR.ir(messages,
          run: %{run_id: "run", parent_turn_ref: "parent"},
          tools:
            Enum.map(["judgment_decision", "ask_author", "prose_writing"], &TestRequestIR.tool/1)
        )

      assert {:ok, result} = complete(prompt)
      assert [%{"name" => ^expected, "arguments" => args}] = result.tool_calls

      if expected == "judgment_decision",
        do:
          assert(
            %{action: "explore", explore_request: %{tool: "archive_read", query: "chapters"}} =
              args
          )
    end
  end
end

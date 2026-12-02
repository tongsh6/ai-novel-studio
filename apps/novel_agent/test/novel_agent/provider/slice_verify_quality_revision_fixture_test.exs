defmodule NovelAgent.Provider.SliceVerifyQualityRevisionFixtureTest do
  use ExUnit.Case, async: false

  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Test.Provider.SliceVerify

  @retry_env "SLICE_VERIFY_QUALITY_REVISION_RETRY"
  @body "他猛地侧身。\n他一刀劈下。\n他反手格挡。\n他迈步逼近。\n他咬住暗号ABC123继续逼近。"

  setup do
    old = System.get_env(@retry_env)
    System.delete_env(@retry_env)

    on_exit(fn ->
      if old, do: System.put_env(@retry_env, old), else: System.delete_env(@retry_env)
    end)

    :ok
  end

  test "local quality revision rewrites only the finding sentence range and preserves bytes outside" do
    assert {:ok, result} = complete(quality_prompt())

    assert [%{name: "revise_pending_artifact"} = call] = result.tool_calls
    assert call.id == "native-revision"
    assert [item] = call.arguments["items"]
    assert item["target_segment_ids"] == ["seg-authorized"]
    assert call.arguments["target_segment_ids"] == ["seg-authorized"]
    assert call.arguments["pending_artifact_ref"] == "as-source"
    assert item["body"] =~ "他猛地侧身让过刃锋"
    refute item["body"] =~ "ABC123"
  end

  test "retry env only injects current quality revision after its own failed validation" do
    System.put_env(@retry_env, "1")

    for _attempt <- 1..2 do
      assert {:ok, invalid} = complete(quality_prompt())
      assert [%{id: "native-revision", arguments: %{}}] = invalid.tool_calls
    end

    assert {:ok, valid} = complete(retry_prompt())
    assert [%{id: "native-revision"} = call] = valid.tool_calls
    assert is_list(call.arguments["items"])
    assert hd(call.arguments["items"])["body"] != @body
  end

  test "retry env ignores a failed validation from an earlier operation scope" do
    System.put_env(@retry_env, "1")

    assert {:ok, invalid} = complete(quality_prompt_with_earlier_failure())
    assert [%{arguments: %{}}] = invalid.tool_calls
  end

  test "retry env does not alter source writer or other operations" do
    System.put_env(@retry_env, "1")

    assert {:ok, source} = complete(source_writer_prompt())
    assert [%{name: "submit_tentative_artifact"} = call] = source.tool_calls
    assert is_list(call.arguments["items"])
    assert hd(call.arguments["items"])["body"] =~ "他猛地侧身。"
  end

  test "multi-step stimulus distinguishes replay from new logical correction" do
    System.put_env(@retry_env, "2")

    alias NovelAgent.Test.Provider.SliceVerifyQualityRevision

    assert {:error, %{type: :connection_refused}} =
             SliceVerifyQualityRevision.transport_failure(quality_prompt(), %{
               owner_refs: %{attempt_index: 1}
             })

    assert SliceVerifyQualityRevision.transport_failure(quality_prompt(), %{
             owner_refs: %{attempt_index: 2}
           }) == nil

    assert SliceVerifyQualityRevision.transport_failure(retry_prompt(), %{
             owner_refs: %{attempt_index: 1}
           }) == nil

    assert SliceVerifyQualityRevision.transport_failure(source_writer_prompt(), %{
             owner_refs: %{attempt_index: 1}
           }) == nil

    assert {:ok, first} = complete(quality_prompt())
    assert [%{arguments: %{}}] = first.tool_calls

    assert {:ok, second} = complete(retry_prompt())
    assert [%{arguments: %{"items" => []}}] = second.tool_calls

    second_call =
      NovelTest.TestRequestIR.assistant("", [
        NovelTest.TestRequestIR.tool_call(
          "revise_pending_artifact",
          %{"items" => []},
          "second-native-call"
        )
      ])

    second_receipt =
      NovelTest.TestRequestIR.validation(
        "second-native-call",
        "failed",
        "capability_not_available"
      )

    assert {:ok, third} =
             complete(quality_prompt(retry_history() ++ [second_call, second_receipt]))

    assert [%{arguments: %{"items" => [item]}}] = third.tool_calls
    refute item["body"] == @body
  end

  defp complete(prompt) do
    with {:ok, result} <- SliceVerify.complete(%SliceVerify{}, nil, prompt, %InferenceParams{}) do
      calls =
        Enum.map(result.tool_calls, fn call ->
          Map.update!(call, :arguments, &Jason.decode!(Jason.encode!(&1)))
        end)

      {:ok, %{result | tool_calls: calls}}
    end
  end

  defp quality_prompt(history \\ []) do
    prompt(quality_scope(), history)
  end

  defp retry_prompt do
    quality_prompt(retry_history())
  end

  defp retry_history do
    failed =
      NovelTest.TestRequestIR.validation(
        "native-revision",
        "failed",
        "capability_not_available"
      )

    call =
      NovelTest.TestRequestIR.assistant("", [
        NovelTest.TestRequestIR.tool_call(
          "revise_pending_artifact",
          %{},
          "native-revision"
        )
      ])

    [call, failed]
  end

  defp quality_prompt_with_earlier_failure do
    earlier = quality_prompt()
    [system, base, _earlier_scope] = earlier.messages
    [call, failed] = retry_history()

    %{
      earlier
      | messages:
          [system, base] ++
            [scope_message(source_writer_scope()), call, failed, scope_message(quality_scope())]
    }
  end

  defp scope_message(scope), do: NovelTest.TestRequestIR.scope(scope)

  defp source_writer_prompt do
    source_writer_scope() |> prompt()
  end

  defp source_writer_scope do
    %{
      operation: %{
        capability: "prose_writing",
        artifact_type: "prose_fragment",
        creative_brief: "写第02章：矿区追击战正文草稿，短促动作追击",
        context_text: "## 目标章结构\n- 计划摘要：主角在废弃矿区遭遇巡检傀儡，短促的动作追击中且战且退。"
      }
    }
  end

  defp quality_scope do
    %{
      operation: %{
        quality_revision: %{
          modification_scope: "target_segments",
          target_artifact_ref: "as-source",
          quality_finding_refs: ["finding-1"],
          target_segments: [%{segment_id: "seg-authorized", raw: "他猛地侧身。\n他一刀劈下。\n他反手格挡。"}]
        }
      }
    }
  end

  defp prompt(scope, history \\ []) do
    NovelTest.TestRequestIR.ir(
      [
        NovelTest.TestRequestIR.system("identity_ref: identity:authoring/v1"),
        NovelTest.TestRequestIR.base("【应用数据 · application_base · 非作者原话】\n输出契约。"),
        NovelTest.TestRequestIR.scope(scope)
      ] ++ history,
      tools:
        if(scope.operation[:quality_revision],
          do: [
            NovelTest.TestRequestIR.tool("judgment_decision", %{type: "object"}),
            NovelTest.TestRequestIR.tool("revise_pending_artifact", %{type: "object"})
          ],
          else: [
            NovelTest.TestRequestIR.tool("submit_tentative_artifact", %{
              type: "object",
              properties: %{items: %{type: "array"}}
            })
          ]
        ),
      projection:
        if(scope.operation[:quality_revision],
          do: %{},
          else: %{tool_choice: "submit_tentative_artifact"}
        )
    )
  end
end

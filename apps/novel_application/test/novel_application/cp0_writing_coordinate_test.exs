defmodule NovelApplication.CP0WritingCoordinateTest do
  @moduledoc """
  VS-00C CP0：WritingCoordinate + MissingPolicyResult 接入执行链。

  核心不变量：
  - hard missing（作者显式命名的目标章不存在）→ 不调用 provider，产出可解释 TurnResult。
  - 目标章存在 / 未命名续写 → 正常调用 provider（无回归）。
  """
  use ExUnit.Case, async: true

  alias NovelAgent.Provider.Execution
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelApplication.TurnExecutionService
  alias NovelDomain.DialogueContext
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan

  defp frame do
    %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame-cp0",
      turn_id: "turn-cp0",
      workspace_id: "work-cp0",
      primary: true,
      frame_type: :execution_candidate,
      source_refs: %{},
      dialogue_goal: %{summary: "重写本章"},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: "好的"},
      evidence_summary: %{},
      uncertainty: []
    }
  end

  # requested = 作者点名原文（planner requested_chapter_raw）；
  # matched = planner 精确匹配到列表的章（target_chapter，未匹配为 nil）。
  defp plan(intent, requested, matched) do
    action =
      %{
        action_id: "act-cp0",
        action_type: :capability_invocation,
        summary: "正文",
        target_ref: "prose_writing",
        write_intent: :tentative,
        risk_hint: :low,
        authoring_intent: intent,
        requested_chapter_raw: requested,
        target_chapter: matched
      }

    %MicroPlan{
      plan_id: "plan-cp0",
      turn_id: "turn-cp0",
      frame_ref: "frame-cp0",
      plan_goal: %{summary: "正文"},
      risk_hint: :low,
      proposed_actions: [action]
    }
  end

  defp context(chapters),
    do: %DialogueContext{
      work_id: "work-cp0",
      current_chapters: chapters,
      structured_chapters:
        Enum.with_index(chapters, 1)
        |> Enum.map(fn {title, seq} ->
          %{
            id: "11111111-1111-4111-8111-" <> String.pad_leading(Integer.to_string(seq), 12, "0"),
            title: title,
            seq: seq,
            has_prose: true
          }
        end)
    }

  defp raising_result_fn do
    fn _prompt -> flunk("provider 不应被调用：hard missing 必须短路") end
  end

  defp recording_result_fn(agent) do
    fn prompt ->
      Agent.update(agent, &[prompt | &1])

      {:ok,
       %{
         content: "",
         tool_calls:
           TestAgenticLoopFixtures.native_tool_calls("submit_tentative_artifact", %{
             items: [
               %{"item_id" => "i1", "title" => "稿", "body" => "正文", "rationale" => nil}
             ]
           })
       }}
    end
  end

  describe "hard missing → 不调 provider" do
    test "重写显式命名的不存在章：provider 未被调用 + 可解释回复 + 无 artifact" do
      {turn_result, trace, _transcript} =
        TurnExecutionService.execute(%{
          frame: frame(),
          plan: plan(:rewrite, "第99章", nil),
          context: context(["第一章", "第二章"]),
          author_input: %{text: "重写第99章"},
          provider_execution: %Execution{result_fn: raising_result_fn()}
        })

      assert turn_result.assistant_message.text =~ "没有找到"
      assert turn_result.assistant_message.text =~ "第99章"
      refute Map.has_key?(turn_result, :adoption_state)
      refute Map.has_key?(turn_result, :tool_result)
      assert turn_result.truthfulness.tool_called == false
      assert turn_result.orchestrator_decision.first_blocking_gate == "missing_policy"
      assert turn_result.trace_summary.first_blocking_gate == "missing_policy"
      assert turn_result.trace_summary.no_tool_reason == "target_chapter_not_found"
      assert trace.gate_order_version == "adr-0005-v2"
      assert List.last(trace.gate_result_refs).gate == "missing_policy"
    end

    test "坏 ref、不存在 ref、跨作品 ref、失败索引均在 Writer 前短路，不按正确标题重选" do
      context = context(["第一章"])
      [owned] = context.structured_chapters
      foreign_id = "22222222-2222-4222-8222-000000000001"
      foreign = %{id: foreign_id, work_id: "foreign-work", title: "第一章", seq: 1}
      own_ref = "chapter:" <> owned.id
      p = plan(:continuation, "第一章", "第一章")
      [action] = p.proposed_actions

      cases = [
        {"bad-ref", fn _ -> [owned] end},
        {"chapter:33333333-3333-4333-8333-000000000001", fn _ -> [owned] end},
        {"chapter:" <> foreign_id, fn _ -> [owned, foreign] end},
        {own_ref, fn _ -> raise "index unavailable" end}
      ]

      for {ref, index_reader} <- cases do
        {result, _trace, _transcript} =
          TurnExecutionService.execute(%{
            frame: frame(),
            plan: %{p | proposed_actions: [Map.put(action, :target_chapter_ref, ref)]},
            context: context,
            author_input: %{text: "继续写第一章"},
            chapter_index_reader: index_reader,
            chapter_prose_reader: fn _, _ -> flunk("无有效目标不得读取正文") end,
            provider_execution: %Execution{result_fn: raising_result_fn()}
          })

        refute Map.has_key?(result, :adoption_state)
        refute Map.has_key?(result, :tool_result)
        assert result.truthfulness.tool_called == false
      end
    end

    test "续写显式命名的不存在章：同样短路" do
      {turn_result, _trace, _transcript} =
        TurnExecutionService.execute(%{
          frame: frame(),
          plan: plan(:continuation, "番外", nil),
          context: context(["第一章"]),
          author_input: %{text: "续写番外"},
          provider_execution: %Execution{result_fn: raising_result_fn()}
        })

      assert turn_result.assistant_message.text =~ "没有找到"
    end
  end

  describe "非缺失 → 正常调 provider（无回归）" do
    test "重写存在的章：provider 被调用并产出 artifact" do
      {:ok, agent} = Agent.start_link(fn -> [] end)
      reader = fn _w, "chapter:11111111-1111-4111-8111-000000000001" -> "第一章已有正文" end

      {turn_result, _trace, _transcript} =
        TurnExecutionService.execute(%{
          frame: frame(),
          plan: plan(:rewrite, "第一章", "第一章"),
          context: context(["第一章", "第二章"]),
          author_input: %{text: "重写第一章"},
          provider_execution: %Execution{result_fn: recording_result_fn(agent)},
          chapter_prose_reader: NovelApplication.TestAgenticLoopFixtures.prose_reader(reader)
        })

      assert length(Agent.get(agent, & &1)) == 1
      assert Map.has_key?(turn_result, :adoption_state)
    end

    test "未命名目标章但计划明确选择第二章：正常续写" do
      {:ok, agent} = Agent.start_link(fn -> [] end)
      reader = fn _w, "chapter:11111111-1111-4111-8111-000000000002" -> "第二章已有正文" end

      {_turn_result, _trace, _transcript} =
        TurnExecutionService.execute(%{
          frame: frame(),
          plan: plan(:continuation, nil, "第二章"),
          context: context(["第一章", "第二章"]),
          author_input: %{text: "接着往下写"},
          provider_execution: %Execution{result_fn: recording_result_fn(agent)},
          chapter_prose_reader: NovelApplication.TestAgenticLoopFixtures.prose_reader(reader)
        })

      assert length(Agent.get(agent, & &1)) == 1
    end

    test "确认派发路径：真实当前索引已匹配，不需要作者重述目标" do
      {:ok, agent} = Agent.start_link(fn -> [] end)

      {_turn_result, _trace, _transcript} =
        TurnExecutionService.execute(%{
          frame: frame(),
          plan: plan(:rewrite, "第99章", "第99章"),
          context: nil,
          chapter_index_reader: fn "work-cp0" ->
            [%{id: "11111111-1111-4111-8111-000000000099", title: "第99章", seq: 99}]
          end,
          chapter_prose_reader:
            NovelApplication.TestAgenticLoopFixtures.prose_reader(fn "work-cp0",
                                                                     "chapter:11111111-1111-4111-8111-000000000099" ->
              "已采纳正文"
            end),
          author_input: %{text: "确认执行"},
          source_turn_ref: "turn-source",
          provider_execution: %Execution{result_fn: recording_result_fn(agent)}
        })

      assert length(Agent.get(agent, & &1)) == 1
    end
  end
end

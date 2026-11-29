defmodule NovelApplication.CP3StructuredContextTest do
  @moduledoc """
  VS-00C CP3：结构对象分层进入 prose_writing 上下文。

  current_chapters 标题列表继续服务 planner；tool 侧额外消费 structured_chapters，
  在 L2 注入目标章计划摘要、顺序与前后章位置。
  """
  use ExUnit.Case, async: true

  alias NovelAgent.Provider.Execution
  alias NovelApplication.TestAgenticLoopFixtures
  alias NovelApplication.TurnExecutionService
  alias NovelCommon.RequestIR
  alias NovelDomain.AssemblyPolicy
  alias NovelDomain.DialogueContext
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan
  alias NovelTest.TestProviderPrompt

  @work "work-cp3"

  test "写第 N 章首稿时 prompt 含目标章计划摘要与卷内位置" do
    {turn_result, request} =
      run(
        action: %{
          authoring_intent: nil,
          requested_chapter_raw: nil,
          target_chapter: "第二章：旧服务器里的残诀"
        },
        context: %DialogueContext{
          work_id: @work,
          current_chapters: [
            "第一章：底层灵气账单",
            "第二章：旧服务器里的残诀",
            "第三章：地下链路"
          ],
          structured_chapters: [
            %{
              id: "11111111-1111-4111-8111-000000000001",
              title: "第一章：底层灵气账单",
              seq: 1,
              summary: "主角发现灵气账单异常。",
              has_prose: true
            },
            %{
              id: "11111111-1111-4111-8111-000000000002",
              title: "第二章：旧服务器里的残诀",
              seq: 2,
              summary: "主角进入旧服务器，找到残缺功法，并第一次尝试突破。",
              has_prose: false
            },
            %{
              id: "11111111-1111-4111-8111-000000000003",
              title: "第三章：地下链路",
              seq: 3,
              summary: "主角顺着功法线索进入地下管网。",
              has_prose: false
            }
          ],
          assembly_policy: AssemblyPolicy.for_tier(:floor)
        }
      )

    assert turn_result.tool_result.status == :succeeded
    prompt = TestAgenticLoopFixtures.prompt_text(request)

    assert prompt =~ "## 目标章结构（写前设计态）"
    assert prompt =~ "目标章：第二章：旧服务器里的残诀（seq=2）"
    assert prompt =~ "计划摘要：主角进入旧服务器，找到残缺功法，并第一次尝试突破。"
    assert prompt =~ "上一章=第一章：底层灵气账单"
    assert prompt =~ "下一章=第三章：地下链路"
    assert prompt =~ "正文状态：尚无已采纳正文"
  end

  test "未供应章计划时保留目标身份，不把标题目录当成计划材料" do
    words = "  写第二章首稿 R05TARGETONLY91\r\n"

    {turn_result, request} =
      run(
        action: %{
          authoring_intent: nil,
          requested_chapter_raw: nil,
          target_chapter: "第二章"
        },
        author_text: words,
        chapter_index_reader: fn @work ->
          [%{id: "11111111-1111-4111-8111-000000000002", title: "第二章", seq: 2}]
        end,
        context: %DialogueContext{
          work_id: @work,
          current_chapters: ["第一章 R05UNREADINDEX91", "第二章"],
          assembly_policy: AssemblyPolicy.for_tier(:floor)
        }
      )

    assert turn_result.tool_result.status == :succeeded
    assert :ok = RequestIR.validate(request)
    assert TestProviderPrompt.author_text(request) == words
    scope = TestProviderPrompt.scope_content(request)
    task = scope["authoring_task"]
    assert task["kind"] == "first_draft"
    assert task["scope"]["refs"] == ["chapter:11111111-1111-4111-8111-000000000002"]

    refute Enum.any?(task["materials"], fn material ->
             material["kind"] in ["target_structure", "dialogue_context", "prior_prose"]
           end)

    refute Enum.any?(request.refs.base_refs, &(&1.ref == "chapter_title:第二章"))
    refute Jason.encode!(scope) =~ "R05TARGETONLY91"

    for wire <- ~w(chat_completions responses_api anthropic_messages) do
      assert {:ok, body} = RequestIR.Projection.project(request, wire)
      encoded = Jason.encode!(body)
      assert length(String.split(encoded, "R05TARGETONLY91")) == 2
      refute encoded =~ "R05UNREADINDEX91"
    end
  end

  test "作者点名章时由模型明确选择真实 ref 后注入结构段" do
    {turn_result, request} =
      run(
        action: %{
          authoring_intent: nil,
          requested_chapter_raw: nil,
          target_chapter: nil,
          target_chapter_ref: "chapter:11111111-1111-4111-8111-000000000002"
        },
        author_text: "请根据已采纳章节计划生成第02章：旧服务器里的残诀正文草稿",
        context: %DialogueContext{
          work_id: @work,
          current_chapters: [
            "第01章：底层灵气账单",
            "第02章：旧服务器里的残诀",
            "第03章：地下链路"
          ],
          structured_chapters: [
            %{
              id: "11111111-1111-4111-8111-000000000001",
              title: "第01章：底层灵气账单",
              seq: 1,
              summary: "主角发现灵气账单异常。",
              has_prose: true
            },
            %{
              id: "11111111-1111-4111-8111-000000000002",
              title: "第02章：旧服务器里的残诀",
              seq: 2,
              summary: "主角进入旧服务器，找到残缺功法，并第一次尝试突破。",
              has_prose: false
            },
            %{
              id: "11111111-1111-4111-8111-000000000003",
              title: "第03章：地下链路",
              seq: 3,
              summary: "主角顺着功法线索进入地下管网。",
              has_prose: false
            }
          ],
          assembly_policy: AssemblyPolicy.for_tier(:floor)
        }
      )

    assert turn_result.tool_result.status == :succeeded
    prompt = TestAgenticLoopFixtures.prompt_text(request)

    assert prompt =~ "## 目标章结构（写前设计态）"
    assert prompt =~ "目标章：第02章：旧服务器里的残诀（seq=2）"
    assert prompt =~ "计划摘要：主角进入旧服务器，找到残缺功法，并第一次尝试突破。"
    assert prompt =~ "上一章=第01章：底层灵气账单"
    assert prompt =~ "下一章=第03章：地下链路"
  end

  defp run(opts) do
    {:ok, agent} = Agent.start_link(fn -> [] end)
    author_text = opts[:author_text] || "写第二章首稿"

    complete = fn prompt ->
      Agent.update(agent, &[prompt | &1])

      {:ok,
       TestAgenticLoopFixtures.native_artifact_result([
         %{item_id: "cp3-item", title: "正文草稿", body: "正文", rationale: nil}
       ])}
    end

    {turn_result, _trace, _transcript} =
      TurnExecutionService.execute(%{
        frame: frame(),
        plan: plan(opts[:action]),
        context: opts[:context],
        chapter_index_reader: opts[:chapter_index_reader],
        author_input: %{text: author_text},
        provider_execution: %Execution{result_fn: complete}
      })

    assert [request] = Agent.get(agent, & &1)
    {turn_result, request}
  end

  defp frame do
    %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame-cp3",
      turn_id: "turn-cp3",
      workspace_id: @work,
      primary: true,
      frame_type: :execution_candidate,
      source_refs: %{},
      dialogue_goal: %{summary: "写作"},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: "写第二章首稿"},
      evidence_summary: %{},
      uncertainty: []
    }
  end

  defp plan(overrides) do
    action =
      Map.merge(
        %{
          action_id: "act-cp3",
          action_type: :capability_invocation,
          summary: "正文",
          target_ref: "prose_writing",
          write_intent: :tentative,
          risk_hint: :low,
          authoring_intent: nil,
          requested_chapter_raw: nil,
          target_chapter: nil
        },
        overrides || %{}
      )

    %MicroPlan{
      plan_id: "plan-cp3",
      turn_id: "turn-cp3",
      frame_ref: "frame-cp3",
      plan_goal: %{summary: "写作"},
      risk_hint: :low,
      proposed_actions: [action]
    }
  end
end

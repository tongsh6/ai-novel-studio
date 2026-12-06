defmodule NovelApplication.B11ACp3VolumeScopeTest do
  @moduledoc """
  B11A CP3（VS-00J §3.2 形态 A）：开新卷范围进入当前 Scope.operation.context_text。

  - `TurnExecutionService` 收到 run 级 `:volume_scope` 时，仅在 plot_outline 动作上注入
    「本轮规划范围（机械给定，不得改）」段（work_skeleton 之后、current_volume_blueprint
    之前），并用 scope 版分卷指令替换全书卷数版指令；
  - 无 scope / 非法 scope 不改变当前操作材料；非 plot_outline 不携带规划范围。
  """
  use ExUnit.Case, async: true

  alias NovelAgent.Provider.Execution
  alias NovelApplication.TurnExecutionService
  alias NovelDomain.AssemblyPolicy
  alias NovelDomain.DialogueContext
  alias NovelDomain.DialogueFrame
  alias NovelDomain.MicroPlan
  alias NovelTest.TestProviderPrompt

  @work "work-b11a-cp3"
  @scope NovelDomain.VolumeScope

  @valid_scope %{
    next_seq: 3,
    current_volume_seq: 2,
    current_volume_title: "第二卷·裂变",
    next_chapter_seq: 8,
    existing_volume_count: 2,
    existing_chapter_count: 7
  }

  @scope_title "## 本轮规划范围（机械给定，不得改）"

  defp context do
    %DialogueContext{
      work_id: @work,
      current_work_snapshot: %{target_length: 140_000, planned_volumes: 3},
      current_chapters: ["第01章：起"],
      structured_chapters: [
        %{title: "第01章：起", seq: 1, summary: "", has_prose: true}
      ],
      assembly_policy: AssemblyPolicy.for_tier(:floor)
    }
  end

  describe "plot_outline prompt 携带本轮规划范围" do
    test "合法 scope：scope 段注入 + scope 版分卷指令替换全书卷数指令 + 顺序正确" do
      prompt = run("plot_outline", %{volume_scope: @valid_scope})

      assert prompt =~ @scope_title
      assert prompt =~ "本轮只规划下一卷：第 3 卷"
      assert prompt =~ "当前已有 2 卷"
      assert prompt =~ "当前卷《第二卷·裂变》"
      assert prompt =~ "下一章号从 8 开始"
      assert prompt =~ "不要重规划已有卷/已有章"
      assert prompt =~ "必须为该卷产出一条「卷蓝图：卷标题｜序号：3｜…」行"
      assert prompt =~ "为该卷开篇章节标注「所属卷：卷标题」"

      # work_skeleton 里的分卷指令也换成 scope 版（不再说「全书分 3 卷」）。
      assert prompt =~ "本轮只规划第 3 卷"
      refute prompt =~ "全书分 3 卷"

      # 顺序：全书规划（work_skeleton）→ 本轮规划范围 → 当前卷蓝图（无卷时省略）。
      assert :binary.match(prompt, "## 全书规划（连载参照）") != :nomatch
      skeleton_at = index(prompt, "## 全书规划（连载参照）")
      scope_at = index(prompt, @scope_title)
      assert skeleton_at < scope_at
    end

    test "无 scope / scope=nil / 非法 scope：当前操作材料逐字节等价" do
      without_scope = run("plot_outline", %{})
      explicit_nil = run("plot_outline", %{volume_scope: nil})
      invalid = run("plot_outline", %{volume_scope: %{next_seq: 0}})
      junk = run("plot_outline", %{volume_scope: "bad"})

      assert explicit_nil == without_scope
      assert invalid == without_scope
      assert junk == without_scope

      refute without_scope =~ @scope_title
      # 既有全书卷数指令仍在（无 scope 的旧行为）。
      assert without_scope =~ "全书分 3 卷"
    end

    test "非 plot_outline 能力即使带 scope 也不注入（scope 只服务规划动作）" do
      prompt = run("prose_writing", %{volume_scope: @valid_scope})

      refute prompt =~ @scope_title
      refute prompt =~ "本轮只规划第 3 卷"
      refute prompt =~ "本轮只规划下一卷"
    end
  end

  describe "VolumeScope.render_section/1 与执行层口径一致" do
    test "执行层注入的段与纯函数渲染一致（同一真源）" do
      prompt = run("plot_outline", %{volume_scope: @valid_scope})
      assert prompt =~ @scope.render_section(@valid_scope)
    end
  end

  # 测试替身消费真实 creative Operation；材料由当前 native Scope 提供。
  defp run(target_ref, overrides) do
    {:ok, agent} = Agent.start_link(fn -> [] end)

    complete = fn prompt ->
      call_index =
        Agent.get_and_update(agent, fn calls -> {length(calls) + 1, [prompt | calls]} end)

      {:ok,
       %{
         provider_call_ref: "pcall-volume-scope-#{call_index}",
         provider_run_ref: "prun-volume-scope-#{call_index}",
         content:
           Jason.encode!([
             %{"item_id" => "c1", "title" => "第1章", "body" => "正文", "rationale" => nil}
           ])
       }}
    end

    input =
      %{
        frame: frame(),
        plan: plan(target_ref),
        context: context(),
        author_input: %{turn_id: "turn-b11a-cp3", text: "创作"},
        provider_execution: %Execution{result_fn: complete}
      }
      |> Map.merge(overrides)

    {_turn_result, _trace, _transcript} = TurnExecutionService.execute(input)

    [request | _] = Agent.get(agent, &Enum.reverse/1)

    assert %{
             "operation" => %{
               "role" => "creative_execution",
               "capability" => ^target_ref,
               "context_text" => context_text
             }
           } = TestProviderPrompt.scope_content(request)

    context_text
  end

  defp index(text, needle), do: :binary.match(text, needle) |> elem(0)

  defp frame do
    %DialogueFrame{
      schema_version: "3.0-draft",
      frame_id: "frame-b11a-cp3",
      turn_id: "turn-b11a-cp3",
      workspace_id: @work,
      primary: true,
      frame_type: :execution_candidate,
      source_refs: %{},
      dialogue_goal: %{summary: "创作"},
      tool_need: %{needs_tool: true, reason_code: :tool_needed},
      execution_readiness: :ready,
      author_visible_draft: %{message: "创作"},
      evidence_summary: %{},
      uncertainty: []
    }
  end

  defp plan(target_ref) do
    %MicroPlan{
      plan_id: "plan-b11a-cp3",
      turn_id: "turn-b11a-cp3",
      frame_ref: "frame-b11a-cp3",
      plan_goal: %{summary: "创作"},
      risk_hint: :low,
      proposed_actions: [
        %{
          action_id: "act-b11a-cp3",
          action_type: :capability_invocation,
          summary: "创作",
          target_ref: target_ref,
          write_intent: :tentative,
          risk_hint: :low,
          authoring_intent: nil,
          requested_chapter_raw: nil,
          target_chapter: nil
        }
      ]
    }
  end
end

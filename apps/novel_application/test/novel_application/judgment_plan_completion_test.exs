defmodule NovelApplication.JudgmentPlanCompletionTest do
  use ExUnit.Case, async: true

  alias NovelApplication.AgentObservationAssembler
  alias NovelApplication.AgentRunFlows.JudgmentPlan
  alias NovelDomain.{AgentPlan, AgentRun}

  @chapter "chapter:11111111-1111-4111-8111-111111111111"
  @other_chapter "chapter:22222222-2222-4222-8222-222222222222"

  test "EX07: a matching delivered prose result satisfies the current goal with evidence" do
    run = run([prose_step("p1")])
    [observation] = observe(run, "p1", "runtime-1", prose_result())
    assert {:complete, decision, _} = decide(run, [observation])
    assert decision.decision_type == :goal_satisfied
    assert decision.observation_refs == [observation.observation_id]
  end

  for {name, changes} <- [
        {"unrelated world candidate", %{tool: "world_building", type: :world_setting}},
        {"wrong primary type despite same tool name", %{type: :world_setting}},
        {"wrong chapter", %{chapter: @other_chapter}},
        {"wrong writing intent", %{intent: :continuation}},
        {"unrelated source result", %{source: "unrelated-tool-result"}},
        {"failed result", %{status: :failed}},
        {"companion without primary", %{pending_type: :character_seed}},
        {"missing primary item", %{missing_item: true}}
      ] do
    test "EX07: #{name} cannot satisfy the prose goal" do
      run = run([prose_step("p1")])
      observations = observe(run, "p1", "runtime-1", prose_result(unquote(Macro.escape(changes))))
      assert_wait(run, observations)
    end
  end

  test "EX07: a different runtime step or run cannot donate a completion receipt" do
    run = run([prose_step("p1")])
    assert_wait(run, observe(run, "p1", "uncommitted-runtime", prose_result()))

    foreign = %{run | run_id: "foreign-run"}
    assert_wait(run, observe(foreign, "p1", "runtime-1", prose_result()))
  end

  test "EX07: old goal evidence does not become current after a steer" do
    previous = run([prose_step("p1")])
    observations = observe(previous, "p1", "runtime-1", prose_result())
    current = %{previous | goal: %{previous.goal | version: 2}}
    assert_wait(current, observations)

    revised = %{current | plan: %{current.plan | goal_version: 2, version: 2}}
    assert_wait(revised, observations)
  end

  test "EX07: each planned delivery needs its own result; revised prefix keeps its contribution" do
    first = run([outline_step("o1")])
    [outline] = observe(first, "o1", "runtime-1", outline_result())

    revised = run([outline_step("o1"), prose_step("p1")], version: 2)
    assert_wait(revised, [outline])
    assert_wait(revised, observe(revised, "o1", "runtime-1", prose_result()))

    [prose] = observe(revised, "p1", "runtime-2", prose_result())
    assert {:complete, decision, _} = decide(revised, [outline, prose])

    assert MapSet.new(decision.observation_refs) ==
             MapSet.new([outline.observation_id, prose.observation_id])
  end

  test "EX07: an old candidate does not satisfy a different plan step with identical capability" do
    run = run([prose_step("p1"), prose_step("p2")])
    observations = observe(run, "p1", "runtime-1", prose_result())
    assert_wait(run, observations)
  end

  test "EX07: evidence must survive the real delivery selection" do
    run = run([prose_step("p1")])
    result = prose_result()
    observations = observe(run, "p1", "runtime-1", result)

    assert {:complete, _, _} =
             decide(run, AgentObservationAssembler.confirm_plan_delivery(observations, result))

    assert_wait(run, AgentObservationAssembler.confirm_plan_delivery(observations, nil))

    changed = put_in(result, [:adoption_state, :pending], [])
    assert_wait(run, AgentObservationAssembler.confirm_plan_delivery(observations, changed))
  end

  # All professional planners must honor the same evidence boundary as JudgmentPlan.
  for {flow, tool, type} <- [
        {NovelApplication.AgentRunFlows.CharacterDesignWithContext, "character_design",
         :character_seed},
        {NovelApplication.AgentRunFlows.PlotOutlineWithContext, "plot_outline", :outline_draft},
        {NovelApplication.AgentRunFlows.ProseDraftingWithQuality, "prose_writing",
         :prose_fragment}
      ] do
    test "#{inspect(flow)} requires a committed, current, exact planned delivery" do
      flow = unquote(flow)
      tool = unquote(tool)
      type = unquote(type)
      planned = Map.put(step("p1", tool), :artifact_type, type)
      run = run([planned])
      run = %{run | profile_ref: flow.profile_ref()}
      delivered = result(%{tool: tool, type: type})
      [receipt] = observe(run, "p1", "runtime-1", delivered)

      decide = fn current, observations ->
        flow.next_step_planner(%{}).(current, 5, %{
          stage_state: %{agent_plan_cursor: length(current.plan.steps)},
          observations: observations
        })
      end

      assert {:complete, decision, _} = decide.(run, [receipt])
      assert decision.observation_refs == [receipt.observation_id]

      for invalid <- [
            AgentObservationAssembler.confirm_plan_delivery([receipt], nil),
            observe(run, "other-step", "runtime-1", delivered),
            observe(run, "p1", "uncommitted-step", delivered),
            observe(%{run | run_id: "foreign-run"}, "p1", "runtime-1", delivered)
          ] do
        assert {:await_author, _, _} = decide.(run, invalid)
      end

      current = %{run | goal: %{run.goal | version: 2}}
      assert {:await_author, _, _} = decide.(current, [receipt])

      changed = %{run | plan: %{run.plan | plan_id: "new-plan"}}
      assert {:await_author, _, _} = decide.(changed, [receipt])
    end
  end

  for {tool, type} <- [
        {"world_building", :world_setting},
        {"character_evolution", :character_evolution_seed}
      ] do
    test "主 Agent 的 #{tool} 计划只能由已提交的当前精确交付收束" do
      assert_native_delivery(unquote(tool), unquote(type))
    end
  end

  defp assert_native_delivery(tool, type) do
    planned = Map.put(step("p1", tool), :artifact_type, type)
    run = %{run([planned]) | profile_ref: "judgment_loop_v1"}
    delivered = result(%{tool: tool, type: type})
    [receipt] = observe(run, "p1", "runtime-1", delivered)

    assert AgentObservationAssembler.completion_evidence(run, %{observations: [receipt]}) ==
             [receipt.observation_id]

    refute AgentObservationAssembler.incomplete_plan_delivery?(run, [receipt])

    for invalid <- [
          AgentObservationAssembler.confirm_plan_delivery([receipt], nil),
          observe(run, "other-step", "runtime-1", delivered),
          observe(run, "p1", "uncommitted-step", delivered),
          observe(%{run | run_id: "foreign-run"}, "p1", "runtime-1", delivered)
        ] do
      assert AgentObservationAssembler.incomplete_plan_delivery?(run, invalid)
      assert AgentObservationAssembler.completion_evidence(run, %{observations: invalid}) == []
    end

    current = %{run | goal: %{run.goal | version: 2}}

    assert AgentObservationAssembler.completion_evidence(current, %{observations: [receipt]}) ==
             []

    changed = %{run | plan: %{run.plan | plan_id: "new-plan"}, plan_ref: "new-plan"}
    assert AgentObservationAssembler.incomplete_plan_delivery?(changed, [receipt])
  end

  defp assert_wait(run, observations) do
    assert {:await_author, decision, _} = decide(run, observations)
    assert "plan_exhausted_without_completion" in decision.reason_codes
  end

  defp decide(run, observations) do
    JudgmentPlan.next_step_planner(%{}).(run, 5, %{
      stage_state: %{agent_plan_cursor: length(run.plan.steps)},
      observations: observations
    })
  end

  defp observe(run, plan_step_ref, runtime_step_ref, result) do
    AgentObservationAssembler.from_turn_result(result, %{
      run_id: run.run_id,
      step_id: runtime_step_ref,
      goal_version: run.goal.version,
      plan_ref: run.plan.plan_id,
      plan_step_ref: plan_step_ref
    })
  end

  defp run(steps, opts \\ []) do
    version = Keyword.get(opts, :version, 1)

    {:ok, plan} =
      AgentPlan.new(%{
        plan_id: "plan-1",
        run_ref: "run-1",
        version: version,
        goal_version: 1,
        steps: steps
      })

    {:ok, run} =
      AgentRun.new(%{
        run_id: "run-1",
        workspace_id: "work-1",
        work_id: "work-1",
        session_id: "session-1",
        parent_turn_ref: "author-turn",
        profile_ref: "judgment_plan_v1",
        goal: %{text: "完成当前正文及计划要求的交付", version: 1},
        plan: plan,
        plan_ref: plan.plan_id,
        plan_version: version,
        completed_step_refs: Enum.map(1..length(steps), &"runtime-#{&1}"),
        authority_scope: %{
          production_write: false,
          allowed_tools: ["prose_writing", "plot_outline", "world_building"]
        },
        budget: %{
          max_steps: 10,
          max_tool_calls: 10,
          max_provider_calls: 10,
          max_replans: 0,
          max_pending_artifacts: 10
        }
      })

    run
  end

  defp prose_step(id) do
    step(id, "prose_writing")
    |> Map.merge(%{authoring_intent: :rewrite, target_chapter_ref: @chapter})
  end

  defp outline_step(id), do: step(id, "plot_outline")

  defp step(id, tool) do
    %{
      step_id: id,
      kind: :act,
      description: "交付当前步骤所需创作结果",
      success_criteria: ["candidate_delivered"],
      depends_on: [],
      target_tool_ref: tool,
      write_intent: :tentative,
      risk_hint: :low
    }
  end

  defp prose_result(changes \\ %{}) do
    result(
      Map.merge(
        %{tool: "prose_writing", type: :prose_fragment, chapter: @chapter, intent: :rewrite},
        changes
      )
    )
  end

  defp outline_result, do: result(%{tool: "plot_outline", type: :outline_draft})

  defp result(attrs) do
    tool_result_id = "result-#{attrs.tool}"
    item = %{item_id: "item-#{attrs.tool}", title: "候选", body: "实际候选内容"}
    missing = if attrs[:missing_item], do: [], else: [item]

    %{
      tool_result: %{
        tool_result_id: tool_result_id,
        tool_name: attrs.tool,
        status: Map.get(attrs, :status, :succeeded),
        output: %{artifact_type: attrs.type, items: [item]}
      },
      adoption_state: %{
        pending: [
          %{
            artifact_id: "artifact-#{attrs.tool}",
            artifact_type: Map.get(attrs, :pending_type, attrs.type),
            source_tool_result_ref: Map.get(attrs, :source, tool_result_id),
            target_chapter_ref: attrs[:chapter],
            authoring_intent: attrs[:intent],
            payload: %{items: missing}
          }
        ]
      }
    }
  end
end

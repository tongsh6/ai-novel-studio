defmodule NovelApplication.ReadonlyBatchCompletionTest do
  use ExUnit.Case, async: false

  alias Ecto.Adapters.SQL.Sandbox
  alias NovelAgent.Provider.Execution
  alias NovelApplication.{AgentRunService, DialoguePlanningService, WorkService}
  alias NovelApplication.{TestAgentEventRelay, TestAgentRunCleanup}
  alias NovelApplication.TestAgenticLoopFixtures, as: Fixtures
  alias NovelPersistence.{Repo, WorkSessionRepo}

  setup do
    :ok = Sandbox.checkout(Repo)
    Sandbox.mode(Repo, {:shared, self()})
    {:ok, work} = WorkService.create(%{title: "只读批量完成资格"})
    {:ok, session} = WorkSessionRepo.create(%{work_id: work.id, title: "隔离会话"})
    %{work: work, session: session}
  end

  test "actual empty collections are successful reads", context do
    state = execute_batch(context, %{})
    assert state.run.status == :completed
    assert state.final_turn_result.status == "completed"
    assert state.final_turn_result.assistant_message.text =~ "4/4"
    assert %{status: :ok, count: 0} = item(state, "characters")
    assert %{status: :ok, count: 0} = item(state, "rules")
    assert "goal_satisfied" in terminal_event(state).reason_codes
    assert_accounting(state)
  end

  for {scenario, failed_refs} <- [
        {:returned_error, ["characters"]},
        {:unknown_data, ["characters"]},
        {:wrong_shape, ["characters"]},
        {:raised_error, ["characters"]},
        {:worker_exit, ["characters"]},
        {:all_failed, ["work_profile", "characters", "rules", "stats"]}
      ] do
    test "#{scenario} preserves item identity and never claims the whole goal is satisfied",
         context do
      scenario = unquote(scenario)
      failed_refs = unquote(failed_refs)
      state = execute_batch(context, readers(scenario))

      assert state.run.status == :completed
      assert state.final_turn_result.status == "failed_recoverable"
      assert state.final_turn_result.assistant_message.text =~ "#{4 - length(failed_refs)}/4"
      assert state.final_turn_result.assistant_message.text =~ "未完成"
      refute "goal_satisfied" in terminal_event(state).reason_codes

      assert Enum.sort(Enum.map(state.observations, & &1.structured_payload.item_ref)) ==
               ["characters", "rules", "stats", "work_profile"]

      for ref <- failed_refs do
        assert %{status: :error, count: nil} = item(state, ref)

        event =
          Enum.find(
            state.events,
            &(&1.event_type == :tool_completed and &1.payload[:item_ref] == ref)
          )

        assert event.payload.status == :error
        assert "readonly_batch_item_failed" in event.reason_codes
        refute "readonly_batch_item_read" in event.reason_codes
      end

      final = Enum.find(state.events, &("goal_unfulfilled" in &1.reason_codes))
      assert final.payload.loop_decision_type == :no_progress

      assert Enum.sort(final.payload.observation_refs) ==
               Enum.sort(Enum.map(state.observations, & &1.observation_id))

      assert_accounting(state)
    end
  end

  defp readers(:returned_error), do: %{characters: fn -> {:error, :reader_unavailable} end}
  defp readers(:unknown_data), do: %{characters: fn -> nil end}
  defp readers(:wrong_shape), do: %{characters: fn -> %{name: "not a collection"} end}
  defp readers(:raised_error), do: %{characters: fn -> raise "reader failed" end}
  defp readers(:worker_exit), do: %{characters: fn -> exit(:reader_lost) end}

  defp readers(:all_failed) do
    Map.new([:work_profile, :characters, :rules, :stats], &{&1, fn -> {:error, :unavailable} end})
  end

  defp execute_batch(context, readers) do
    plan =
      Fixtures.plan_tool_call_result(
        "读取四项上下文，再汇总实际结果。",
        [
          Fixtures.plan_step("readonly_batch_read", "readonly_batch", "读取作品、角色、规则和统计"),
          Fixtures.plan_step("readonly_batch_finalize", "readonly_batch", "汇总实际读取结果")
        ]
      )

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :readonly_batch_context,
        %{
          text: "只读四项作品上下文，不修改作品。",
          workspace_id: "ws-readonly-completion",
          work_id: context.work.id,
          session_id: context.session.id,
          turn_id: "turn-readonly-completion",
          readonly_readers: readers
        },
        nil,
        %Execution{result_fn: fn _ -> {:ok, plan} end}
      )

    parent = self()

    assert {:ok, run_id} =
             AgentRunService.start_bounded(
               TestAgentEventRelay.observe(spec.run_attrs, fn event ->
                 send(parent, {:agent_event, event.event_type, event})
               end),
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    TestAgentRunCleanup.register_run(run_id)
    TestAgentEventRelay.collect_agent_events_until(:run_completed, 3_000)
    assert {:ok, state} = AgentRunService.state(run_id)
    state
  end

  defp item(state, ref) do
    Enum.find_value(state.observations, fn observation ->
      payload = observation.structured_payload
      if payload.item_ref == ref, do: payload
    end)
  end

  defp terminal_event(state), do: Enum.find(state.events, &(&1.event_type == :run_completed))

  defp assert_accounting(state) do
    assert state.run.authority_scope.production_write == false
    assert state.run.consumed_budget.provider_calls == 1
    assert state.run.consumed_budget.tool_calls == 4
    assert state.run.pending_artifact_refs == []
    assert state.final_turn_result.adoption_state.pending == []
  end
end

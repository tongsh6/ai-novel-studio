Code.require_file(Path.expand("../support/transcript_compaction_helper.exs", __DIR__))

defmodule NovelApplication.FactInventoryExecutionTest do
  use ExUnit.Case, async: false

  alias NovelAgent.Provider.{AdapterExecution, Result}

  alias NovelApplication.{
    AgentRunService,
    DialoguePlanningService,
    TestAgentEventRelay,
    TestAgentRunCleanup,
    TestTranscriptCompaction,
    WorkService
  }

  alias NovelPersistence.{ProviderRunLog, WorkSessionRepo}

  setup do: TestTranscriptCompaction.setup()

  test "distinct JSON rejection evidence permits a third response within the same run grant", %{
    dependency: dependency
  } do
    {id, attempts} =
      start_inventory(dependency, 3, fn
        1 ->
          {:ok, Result.new("not json")}

        2 ->
          {:ok,
           Result.new(
             ~s([{"artifact_type":"world_rule_seed","item_id":"rule","body":"雨水受配额控制。","rationale":null}])
           )}

        3 ->
          {:ok, Result.new(valid_json())}
      end)

    assert_receive {:terminal, :run_completed, _}, 3_000
    assert_receive {:candidate, result}, 500
    assert result.truthfulness.production_write_performed == false
    assert length(result.adoption_state.pending) == 1
    assert :counters.get(attempts, 1) == 3
    assert_facts(id, 3)

    requests =
      Enum.map(1..3, fn _ ->
        assert_receive {:inventory_request, request}
        request
      end)

    [first, second, third] = requests
    assert Enum.take(second.messages, length(first.messages)) == first.messages
    assert Enum.take(third.messages, length(second.messages)) == second.messages

    for {request, count} <- Enum.with_index(requests) do
      assert request.run.run_id == id

      assert [%{blocks: [%{text: "盘点已存在的规则，只提出候选。"}]}] =
               Enum.filter(request.messages, &(&1.role == "user"))

      assert length(Enum.filter(request.messages, &(&1.role == "assistant"))) == count
      assert length(Enum.filter(request.messages, &(&1.role == "application_notice"))) == count
      assert :ok = NovelCommon.RequestIR.validate(request)
    end
  end

  test "unchanged rejected content stops rather than partitioning the same material", %{
    dependency: dependency
  } do
    {id, attempts} =
      start_inventory(dependency, 7, fn _ -> {:ok, Result.new("same invalid content")} end)

    assert_receive {:terminal, :run_failed, _}, 3_000
    refute_receive {:candidate, _}, 30
    assert :counters.get(attempts, 1) == 2
    assert_facts(id, 2)
  end

  test "unknown transport outcome is not proof to resend or repartition the input", %{
    dependency: dependency
  } do
    {id, attempts} =
      start_inventory(dependency, 7, fn
        1 -> {:error, %{type: :timeout, message: "unknown dispatch outcome", retryable: true}}
        _ -> {:ok, Result.new(valid_json())}
      end)

    assert_receive {:terminal, :run_failed, _}, 3_000
    refute_receive {:candidate, _}, 30
    assert :counters.get(attempts, 1) == 1
    assert_facts(id, 1)
  end

  test "actual grant exhaustion during JSON correction awaits the author without another dispatch",
       %{dependency: dependency} do
    {id, attempts} = start_inventory(dependency, 2, fn n -> {:ok, Result.new("invalid #{n}")} end)
    assert_receive {:terminal, :awaiting_author, _}, 3_000
    refute_receive {:candidate, _}, 30
    assert :counters.get(attempts, 1) == 2
    assert_facts(id, 2)
  end

  test "actual degeneration partitions the material, all children must succeed before delivery",
       %{dependency: dependency} do
    {id, attempts} =
      start_inventory(dependency, 3, fn
        1 -> degenerate_response()
        2 -> {:ok, Result.new(valid_json("left", "依据第1章"))}
        3 -> {:ok, Result.new(valid_json("right", "依据第5章"))}
      end)

    assert_receive {:terminal, :run_completed, _}, 3_000
    assert_receive {:candidate, result}
    assert result.tool_result.output.material_batch_fallback == true
    assert result.tool_result.output.material_count == 8
    assert Enum.sort(Enum.map(result.tool_result.output.items, & &1.item_id)) == ["left", "right"]
    assert :counters.get(attempts, 1) == 3
    assert_facts(id, 3)

    assert_receive {:inventory_request, full}
    assert_receive {:inventory_request, left}
    assert_receive {:inventory_request, right}
    assert material_text(full) =~ "【第8章 "
    assert material_text(left) =~ "【第1章 "
    refute material_text(left) =~ "【第5章 "
    assert material_text(right) =~ "【第5章 "
    refute material_text(right) =~ "【第1章 "
  end

  test "successful first partition is not full delivery when the remaining partition has no grant",
       %{dependency: dependency} do
    {id, attempts} =
      start_inventory(dependency, 2, fn
        1 -> degenerate_response()
        2 -> {:ok, Result.new(valid_json("left", "依据第1章"))}
      end)

    assert_receive {:terminal, :awaiting_author, _}, 3_000
    refute_receive {:candidate, _}, 30
    assert :counters.get(attempts, 1) == 2
    assert_facts(id, 2)
    assert {:ok, state} = AgentRunService.state(id)
    assert state.run.pending_artifact_refs == []

    assert Enum.sort(Enum.map(ProviderRunLog.list_runs(id), & &1.status)) == [
             "completed",
             "failed"
           ]
  end

  test "generic invalid_response without degeneration evidence does not split", %{
    dependency: dependency
  } do
    {id, attempts} =
      start_inventory(dependency, 7, fn _ ->
        {:error, %{type: :invalid_response, message: "empty response", retryable: false}}
      end)

    assert_receive {:terminal, :run_failed, _}, 3_000
    refute_receive {:candidate, _}, 30
    assert :counters.get(attempts, 1) == 1
    assert_facts(id, 1)
  end

  defp degenerate_response,
    do:
      {:error,
       %{
         type: :invalid_response,
         message: "actual degeneration",
         retryable: false,
         details: %{failure_kind: :degenerate_content}
       }}

  defp material_text(request), do: NovelApplication.TestAgenticLoopFixtures.prompt_text(request)

  defp start_inventory(dependency, limit, response) do
    parent = self()
    attempts = :counters.new(1, [])
    {:ok, work} = WorkService.create(%{title: "inventory execution facts"})
    {:ok, session} = WorkSessionRepo.ensure_active_for_work(work.id)

    Application.put_env(:novel_application, :compaction_summary_test_provider, fn ir,
                                                                                  _params,
                                                                                  ctx ->
      assert %{status: "initialized"} = ProviderRunLog.get_run(ctx.provider_run_id)
      :counters.add(attempts, 1, 1)
      send(parent, {:inventory_request, ir})

      AdapterExecution.materialize_result(response.(:counters.get(attempts, 1)), ctx,
        initial_events: AdapterExecution.initial_events(ctx)
      )
    end)

    materials = Enum.map(1..8, &%{seq: &1, title: "第#{&1}章", prose: "雨水按配额控制。"})

    spec =
      DialoguePlanningService.run_spec_for_profile(
        :fact_inventory,
        %{
          text: "盘点已存在的规则，只提出候选。",
          workspace_id: work.id,
          work_id: work.id,
          session_id: session.id,
          turn_id: "inventory-execution",
          material_reader: fn _ -> materials end,
          skeleton_reader: fn _ -> [] end
        },
        nil,
        dependency
      )

    attrs = put_in(spec.run_attrs, [:budget, :max_provider_calls], limit)

    attrs =
      TestAgentEventRelay.observe(attrs, fn event ->
        case event.event_type do
          :artifact_created ->
            send(parent, {:candidate, event.payload.turn_result})

          terminal when terminal in [:run_completed, :run_failed, :awaiting_author] ->
            send(parent, {:terminal, terminal, event})

          _ ->
            :ok
        end
      end)

    assert {:ok, id} =
             AgentRunService.start_bounded(attrs,
               next_step_planner: spec.next_step_planner,
               interaction_input: spec.interaction_input
             )

    TestAgentRunCleanup.register_run(id)
    {id, attempts}
  end

  defp assert_facts(id, n) do
    assert {:ok, state} = AgentRunService.state(id)
    assert state.run.consumed_budget.tool_calls == 1
    assert state.run.consumed_budget.execution_steps == 1
    assert state.run.consumed_budget.provider_calls == n
    assert ProviderRunLog.budget_usage(id) == %{consumed: n, reserved: 0}
    assert length(ProviderRunLog.list_runs(id)) == n
  end

  defp valid_json(id \\ "rule", rationale \\ "依据第1章") do
    Jason.encode!([
      %{
        artifact_type: "world_rule_seed",
        item_id: id,
        title: "雨水配额",
        body: "雨水受配额控制。",
        rationale: rationale
      }
    ])
  end
end

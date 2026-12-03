Code.require_file("../support/transcript_compaction_helper.exs", __DIR__)

defmodule NovelApplication.AgentRunFormalTraceCommitTest do
  use NovelPersistence.DataCase, async: false

  alias NovelAgent.Provider.{AdapterExecution, Execution, Result}
  alias NovelApplication.{AgentRunService, DialoguePlanningService, TraceReplayService}
  alias NovelApplication.TestTranscriptCompaction.CaptureProvider

  alias NovelPersistence.{
    AgentRunLog,
    InteractionLifecycle,
    MemoryLog,
    ProviderRunLog,
    WorkRepo,
    WorkSessionRepo,
    WorkspaceContext
  }

  alias NovelPersistence.Schemas.{Character, DecisionTraceRecord, Mutation}

  setup do
    settings = [
      {:novel_agent, :extra_providers,
       Map.put(
         Map.new(Application.get_env(:novel_agent, :extra_providers, [])),
         :compaction_summary_test,
         CaptureProvider
       )},
      {:novel_application, :compaction_summary_test_provider, &provider_result/3},
      {:novel_application, :auto_maintenance, %{enabled: false}},
      {:novel_application, :agent_run_fact_persistence_enabled, true},
      {:novel_web, :persistence,
       Keyword.put(
         Application.get_env(:novel_web, :persistence, []),
         :inject_real_persistence,
         true
       )}
    ]

    previous =
      Enum.map(settings, fn {app, key, value} ->
        old = Application.fetch_env(app, key)
        Application.put_env(app, key, value)
        {app, key, old}
      end)

    on_exit(fn ->
      Enum.each(previous, fn
        {app, key, {:ok, old}} -> Application.put_env(app, key, old)
        {app, key, :error} -> Application.delete_env(app, key)
      end)
    end)

    {:ok, work} = WorkRepo.create(%{title: "RP10 formal trace commit"})
    {:ok, session} = WorkSessionRepo.create_active(%{work_id: work.id, title: "创作"})

    Repo.insert!(
      Character.changeset(%Character{}, %{
        work_id: work.id,
        name: "林烬",
        role: "主角",
        summary: "以债务驱动行动",
        status: "ACCEPTED"
      })
    )

    %{work: work, session: session}
  end

  test "actual character design commits its result and formal trace together", c do
    {run, writer_turn} = execute(c, :normal)
    assert run.status == "completed"
    assert [entry] = result_rows(c, writer_turn)
    assert [trace] = trace_rows(c, writer_turn)
    assert trace.trace_id == get_in(entry.content, ["turn_result", "trace_summary", "trace_ref"])
    assert trace.turn_result_ref == writer_turn

    assert {:ok, report} =
             TraceReplayService.fetch_turn_report(c.work.id, c.session.id, writer_turn)

    assert report.replay_report.result_status == "complete"
    assert_physical_facts(c, run)
  end

  test "actual formal trace insert failure rolls back the candidate result, not the physical call",
       c do
    Repo.query!("""
    CREATE TEMP TRIGGER rp10_reject_writer_trace BEFORE INSERT ON decision_traces
    WHEN NEW.turn_id LIKE '%:agent:3'
    BEGIN SELECT RAISE(ABORT, 'RP10 trace failure'); END
    """)

    try do
      {run, writer_turn} = execute(c, :normal)
      assert run.status == "failed"
      assert result_rows(c, writer_turn) == []
      assert trace_rows(c, writer_turn) == []

      assert {:error, :trace_not_found} =
               TraceReplayService.fetch_turn_report(c.work.id, c.session.id, writer_turn)

      refute Enum.any?(
               AgentRunLog.list_events(run.id),
               &(&1.event_type == "artifact_created")
             )

      assert_physical_facts(c, run)
    after
      Repo.query!("DROP TRIGGER rp10_reject_writer_trace")
    end
  end

  test "result registration failure cannot leave a formal trace claiming delivery", c do
    {run, writer_turn} = execute(c, :result_error)
    assert run.status == "failed"
    assert result_rows(c, writer_turn) == []
    assert trace_rows(c, writer_turn) == []

    assert {:error, :trace_not_found} =
             TraceReplayService.fetch_turn_report(c.work.id, c.session.id, writer_turn)

    refute Enum.any?(AgentRunLog.list_events(run.id), &(&1.event_type == "artifact_created"))
    assert_physical_facts(c, run)
  end

  test "RP08 inventory commits its actual profile execution and candidate result together", c do
    {run, turn} = execute_specialized(c, :fact_inventory)
    assert run.status == "completed"
    {result, trace, execution} = assert_profile_delivery(c, run, turn, "fact_inventory")
    assert execution["tool_status"] == "succeeded"
    assert execution["result_summary"]["provider_call_count"] == 1
    assert execution["result_summary"]["material_count"] == 1
    assert execution["result_summary"]["material_batch_fallback"] == false
    assert [%{"artifact_type" => "world_rule_seed"}] = result["adoption_state"]["pending"]
    assert trace.no_write_reason =~ "adoption"
    assert length(ProviderRunLog.list_runs(run.id)) == 1
    assert ProviderRunLog.budget_usage(run.id) == %{consumed: 1, reserved: 0}
  end

  test "RP08 ledger review replays its actual report and rule coverage without a provider", c do
    {run, turn} = execute_specialized(c, :ledger_reconciliation)
    assert run.status == "completed"
    {_result, _trace, execution} = assert_profile_delivery(c, run, turn, "ledger_reconcile")
    assert execution["tool_status"] == "succeeded"
    summary = execution["result_summary"]
    assert summary["provider_call_count"] == 0
    assert "arc_stalled" in summary["rules_evaluated"]
    assert is_list(summary["rules_skipped"])
    report = NovelPersistence.ReconciliationReportRepo.latest(c.work.id)
    assert summary["report_id"] == report.id
    assert summary["finding_count"] == report.finding_count
    assert report.adoption_status == "TENTATIVE"
    assert ProviderRunLog.list_runs(run.id) == []
  end

  test "RP08 failed ledger execution is traceable but cannot claim a successful report", c do
    {run, turn} = execute_specialized(c, :ledger_reconciliation, :scan_error)
    {result, _trace, execution} = assert_profile_delivery(c, run, turn, "ledger_reconcile")
    assert result["status"] == "failed_recoverable"
    assert execution["tool_status"] == "failed"
    assert execution["result_summary"]["provider_call_count"] == 0
    refute execution["result_summary"]["report_id"]
    assert NovelPersistence.ReconciliationReportRepo.latest(c.work.id) == nil
    assert ProviderRunLog.list_runs(run.id) == []
  end

  test "RP08 inventory failure has a real failure trace without inventing a tool result", c do
    {run, _turn} = execute_specialized(c, :fact_inventory, :missing_material)
    assert run.status == "failed"
    assert [entry] = result_rows(c, run.parent_turn_ref)
    assert [trace] = trace_rows(c, run.parent_turn_ref)
    assert trace.trace_id == get_in(entry.content, ["turn_result", "trace_summary", "trace_ref"])
    assert trace.decision_type == "fail_with_recovery"
    assert trace.tool_trace_refs == []
    assert ProviderRunLog.list_runs(run.id) == []

    assert {:ok, report} =
             TraceReplayService.fetch_turn_report(c.work.id, c.session.id, run.parent_turn_ref)

    refute report.replay_report.provider_called
  end

  for profile <- [:fact_inventory, :ledger_reconciliation] do
    test "RP08 #{profile} trace write failure does not commit a successful TurnResult", c do
      profile = unquote(profile)

      Repo.query!("""
      CREATE TEMP TRIGGER rp08_reject_trace BEFORE INSERT ON decision_traces
      WHEN NEW.turn_id LIKE '%:agent:inventory:%' OR NEW.turn_id LIKE '%:agent:ledger_reconcile'
      BEGIN SELECT RAISE(ABORT, 'RP08 trace failure'); END
      """)

      try do
        {run, turn} = execute_specialized(c, profile)
        assert run.status == "failed"
        assert result_rows(c, turn) == []
        assert trace_rows(c, turn) == []

        assert {:error, :trace_not_found} =
                 TraceReplayService.fetch_turn_report(c.work.id, c.session.id, turn)

        refute Enum.any?(AgentRunLog.list_events(run.id), fn event ->
                 event.event_type in ["artifact_created", "turn_result_ready"] and
                   get_in(event.payload, ["turn_result", "turn_id"]) == turn
               end)

        assert_specialized_physical_facts(c, run, profile)
      after
        Repo.query!("DROP TRIGGER rp08_reject_trace")
      end
    end
  end

  test "RP08 replay with missing persisted profile step is partial", c do
    {run, turn} = execute_specialized(c, :ledger_reconciliation)
    {_result, _trace, execution} = assert_profile_delivery(c, run, turn, "ledger_reconcile")
    step = Enum.find(AgentRunLog.list_steps(run.id), &(&1.id == execution["step_ref"]))
    Repo.delete!(step)

    assert {:ok, replay} = TraceReplayService.fetch_turn_report(c.work.id, c.session.id, turn)
    assert replay.replay_report.result_status == "partial"
    assert "tool_trace_refs" in replay.replay_report.missing_trace_refs
    assert replay.trace_summary.tool_trace_refs == []
    refute replay.replay_report.provider_called
  end

  defp assert_specialized_physical_facts(_c, run, :fact_inventory) do
    assert length(ProviderRunLog.list_runs(run.id)) == 1
  end

  defp assert_specialized_physical_facts(c, run, :ledger_reconciliation) do
    assert ProviderRunLog.list_runs(run.id) == []

    assert %{adoption_status: "TENTATIVE"} =
             NovelPersistence.ReconciliationReportRepo.latest(c.work.id)
  end

  defp assert_profile_delivery(c, run, turn, tool_name) do
    assert [entry] = result_rows(c, turn)
    result = entry.content["turn_result"]
    assert [trace] = trace_rows(c, turn)
    assert trace.trace_id == result["trace_summary"]["trace_ref"]
    assert trace.turn_result_ref == turn
    assert trace.frame_ref == result["frame_ref"]
    assert trace.plan_ref == run.plan_ref
    assert [execution] = trace.tool_trace_refs
    assert execution["trace_status"] == "profile_execution"
    assert execution["tool_name"] == tool_name

    assert execution["profile_snapshot"] == %{
             "profile_id" => run.profile_ref,
             "allowed_tools" => [tool_name]
           }

    refute Map.has_key?(execution, "registry_snapshot")
    refute Map.has_key?(execution, "grant_summary")

    assert Enum.any?(AgentRunLog.list_steps(run.id), fn step ->
             step.id == execution["step_ref"] and
               step.decision_ref == execution["decision_ref"] and
               step.tool_request_ref == execution["tool_request_ref"] and
               step.tool_result_ref == execution["tool_result_ref"] and
               execution["observation_ref"] in step.observation_refs
           end)

    assert {:ok, replay} = TraceReplayService.fetch_turn_report(c.work.id, c.session.id, turn)
    assert replay.trace_summary.trace_ref == trace.trace_id
    assert replay.trace_summary.tool_trace_refs == trace.tool_trace_refs

    assert Enum.any?(replay.replay_report.chain_summary, fn step ->
             step[:profile_snapshot] == execution["profile_snapshot"] and
               step[:observation_ref] == execution["observation_ref"] and
               step[:result_summary] == execution["result_summary"]
           end)

    refute replay.replay_report.provider_called
    refute "turn_result_ref" in replay.replay_report.missing_trace_refs
    {result, trace, execution}
  end

  defp execute_specialized(c, profile, failure \\ nil) do
    source = NovelFoundation.ID.unique("rp08_source")

    Application.put_env(
      :novel_application,
      :compaction_summary_test_provider,
      &inventory_provider_result/3
    )

    if profile == :ledger_reconciliation and failure != :scan_error do
      {:ok, _} =
        NovelPersistence.LedgerRepository.upsert(%{
          work_id: c.work.id,
          ledger: "arc",
          subject_kind: "character",
          subject_ref: "character:lin",
          subject_label: "林烬",
          status: "STALLED",
          payload: %{"last_seen_seq" => 3},
          source_refs: ["chapter_summary:ch-3"],
          revision: 1
        })
    end

    input = %{
      text: if(profile == :fact_inventory, do: "盘点现有设定。", else: "审读全书脉络。"),
      workspace_id: c.work.id,
      work_id: c.work.id,
      session_id: c.session.id,
      turn_id: source,
      trigger: %{kind: "user_message"},
      interaction_store: &InteractionLifecycle.call/2,
      material_reader: fn _ ->
        if failure == :missing_material,
          do: [],
          else: [%{seq: 1, title: "第一章", prose: "灵石须由行会登记。"}]
      end,
      skeleton_reader: fn _ -> [] end
    }

    input =
      if failure == :scan_error,
        do: Map.put(input, :reconcile_fn, fn _ -> {:error, :db_down} end),
        else: input

    dependency =
      if profile == :fact_inventory do
        Execution.dependency(provider: :compaction_summary_test, model: "rp08", purpose: :tool)
      end

    spec = DialoguePlanningService.run_spec_for_profile(profile, input, nil, dependency)

    {:ok, rid} =
      AgentRunService.start_bounded(spec.run_attrs,
        next_step_planner: spec.next_step_planner,
        provider_execution: dependency,
        interaction_input: spec.interaction_input,
        interaction_store: spec.interaction_store
      )

    NovelApplication.TestAgentRunCleanup.register_run(rid)

    turn =
      source <>
        if(profile == :fact_inventory, do: ":agent:inventory:1", else: ":agent:ledger_reconcile")

    {await_terminal(rid, System.monotonic_time(:millisecond) + 10_000), turn}
  end

  defp inventory_provider_result(_ir, _params, ctx) do
    content =
      Jason.encode!([
        %{
          artifact_type: "world_rule_seed",
          item_id: "registered-stone",
          title: "灵石登记",
          body: "灵石须由行会登记。",
          rationale: "依据第一章",
          evidence_chapters: [1]
        }
      ])

    AdapterExecution.materialize_result({:ok, Result.new(content, nil)}, ctx,
      initial_events: AdapterExecution.initial_events(ctx)
    )
  end

  defp provider_result(ir, _params, ctx) do
    {id, name, args} =
      case NovelCommon.RequestIR.visible_observations(ir) do
        [] ->
          {"rp10-roster", "judgment_decision",
           %{
             "action" => "explore",
             "explore_request" => %{"tool" => "archive_read", "query" => "characters"}
           }}

        [
          %{
            coverage: %{"kind" => "directory"},
            content: %{"facts" => %{"characters" => [%{"name" => "林烬"}]}}
          }
        ] ->
          {"rp10-design", "character_design", character_args()}
      end

    calls = [
      %{
        "id" => id,
        "name" => name,
        "arguments" => args,
        "raw_arguments" => Jason.encode!(args)
      }
    ]

    AdapterExecution.materialize_result({:ok, Result.new("", nil, tool_calls: calls)}, ctx,
      initial_events: AdapterExecution.initial_events(ctx)
    )
  end

  defp character_args do
    %{
      "items" => [
        %{
          "item_id" => "antagonist",
          "title" => "谢无衡",
          "body" => "政治操盘者，与林烬形成镜像冲突。",
          "rationale" => "依据阵容设计反向理想。"
        }
      ]
    }
  end

  defp execute(c, failure) do
    source = NovelFoundation.ID.unique("rp10_source")

    store = fn op, attrs ->
      result = Map.get(attrs, :turn_result) || %{}

      tool =
        get_in(result, ["tool_result", "tool_name"]) || get_in(result, [:tool_result, :tool_name])

      if failure == :result_error and op == :result and tool == "character_design",
        do: {:error, :rp10_result_write_failed},
        else: InteractionLifecycle.call(op, attrs)
    end

    dependency =
      Execution.dependency(
        provider: :compaction_summary_test,
        model: "rp10",
        purpose: :conversation
      )

    assert {:ok, spec} =
             DialoguePlanningService.plan_agent_run(
               %{
                 text: "请先读取角色阵容，再设计一个与主角形成镜像冲突的主要反派。",
                 workspace_id: c.work.id,
                 work_id: c.work.id,
                 session_id: c.session.id,
                 turn_id: source,
                 trigger: %{kind: "user_message"},
                 interaction_store: store,
                 trace_persister: WorkspaceContext.trace_persister()
               },
               WorkspaceContext.context_fetcher_with_query(),
               dependency
             )

    {:ok, rid} =
      AgentRunService.start_bounded(spec.run_attrs,
        next_step_planner: spec.next_step_planner,
        provider_execution: dependency,
        interaction_input: spec.interaction_input,
        interaction_store: store
      )

    NovelApplication.TestAgentRunCleanup.register_run(rid)
    {await_terminal(rid, System.monotonic_time(:millisecond) + 10_000), source <> ":agent:3"}
  end

  defp await_terminal(rid, deadline) do
    case AgentRunLog.get_run(rid) do
      %{status: status} = run when status in ["completed", "failed", "cancelled"] ->
        run

      _ ->
        assert System.monotonic_time(:millisecond) < deadline, "run did not settle"
        Process.sleep(20)
        await_terminal(rid, deadline)
    end
  end

  defp result_rows(c, turn_id),
    do:
      MemoryLog.transcript(c.session.id)
      |> Enum.filter(&(&1.role == "assistant" and &1.turn_id == turn_id))

  defp trace_rows(c, turn_id),
    do:
      Repo.all(
        from(t in DecisionTraceRecord,
          where:
            t.workspace_id == ^c.work.id and t.session_id == ^c.session.id and
              t.turn_id == ^turn_id
        )
      )

  defp assert_physical_facts(c, run) do
    assert run.profile_ref == "judgment_loop_v1"
    assert length(ProviderRunLog.list_runs(run.id)) == 2
    assert ProviderRunLog.budget_usage(run.id) == %{consumed: 2, reserved: 0}

    assert Repo.aggregate(
             from(m in Mutation, where: m.target_scope == ^("work:" <> c.work.id)),
             :count
           ) == 0

    assert [observation] =
             Enum.filter(AgentRunLog.list_events(run.id), fn event ->
               event.event_type == "exploration_observed" and
                 event.visibility == "author" and event.payload["tool"] == "archive_read"
             end)

    assert observation.payload["query"] == "characters"
    assert observation.payload["coverage"]["work_id"] == c.work.id
    assert [%{"name" => "林烬"}] = observation.payload["facts"]["characters"]
    assert is_binary(observation.payload["observation_ref"])
  end
end

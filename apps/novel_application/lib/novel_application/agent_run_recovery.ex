defmodule NovelApplication.AgentRunRecovery do
  @moduledoc """
  Durable AgentRun 恢复编排：核对当前记录、checkpoint 与实际资源账，并经既有
  持久事务收口离线恢复；不拥有新的执行进程、预算或 canonical 历史。
  AgentRunService 仍负责入口作用域和 live owner 查找。
  """

  alias NovelApplication.{AgentRunBudget, AgentRunPersistence, AuthoringCheckpoint}
  alias NovelCommon.Contracts.AgentEvent
  alias NovelFoundation.Enums.{Status, TaskPhase}
  alias NovelPersistence.{AgentRunLog, LongRunTaskLog}

  @terminal_run_statuses ["completed", "cancelled", "failed"]

  def live(record, %{run: run} = state, task, opts) do
    stale_reason = stale_recovery_reason(record, task, Map.put(opts, :runtime_live?, true))

    {run, task} =
      if is_binary(stale_reason),
        do: mark_stale_recovery(run, task, stale_reason),
        else: {run, task}

    event = recovery_event(run, task, runtime_live?: true)

    state
    |> Map.put(:run, run)
    |> Map.put(:recovered?, true)
    |> Map.put(:runtime_live?, true)
    |> Map.put(:long_run_task, task)
    |> Map.put(:recovery_event, event)
  end

  def offline(record, opts) do
    case AgentRunLog.transaction(fn -> recover_offline_checkpoint(record, opts) end) do
      {:ok, state} -> state
      {:error, :provider_accounting_unavailable} = error -> error
      {:error, _reason} -> {:error, :durable_recovery_unavailable}
    end
  end

  defp recover_offline_checkpoint(record, opts) do
    with [] <- Registry.lookup(NovelApplication.AgentRunRegistry, record.id),
         {:ok, fresh} <- current_offline_record(record),
         {:ok, run} <- AgentRunPersistence.restore_run(fresh),
         %{} = task <- LongRunTaskLog.get(run.long_run_task_ref),
         {:ok, run, usage} <- AgentRunBudget.reconcile_provider_usage(run) do
      stale_reason = stale_recovery_reason(fresh, task, Map.put(opts, :runtime_live?, false))
      {run, task} = mark_stale_recovery(run, task, stale_reason)
      event = offline_recovery_event(run, task)

      state =
        %{
          run: run,
          provider_usage: usage,
          remaining_steps: 0,
          current_task?: false,
          recovered?: true,
          runtime_live?: false,
          long_run_task: task,
          recovery_event: event,
          authoring_transcript: nil,
          authoring_history: %{status: :missing},
          stage_state: checkpoint_plan_navigation(run, task, stale_reason)
        }
        |> restore_authoring_transcript(fresh, task)

      {:ok, state}
    else
      {:error, _reason} = error -> error
      _other -> {:error, :durable_recovery_unavailable}
    end
  end

  defp current_offline_record(record) do
    case AgentRunLog.get_run(record.id) do
      %{run_mode: "durable", status: status} = fresh when status not in @terminal_run_statuses ->
        if Map.take(fresh, [:work_id, :session_id, :long_run_task_ref]) ==
             Map.take(record, [:work_id, :session_id, :long_run_task_ref]),
           do: {:ok, fresh},
           else: {:error, :durable_recovery_unavailable}

      _other ->
        {:error, :durable_recovery_unavailable}
    end
  end

  defp checkpoint_plan_navigation(run, task, stale_reason)
       when stale_reason in [nil, "durable_runtime_not_live"] do
    case get_in(task.checkpoint_data || %{}, ["agent_run"]) do
      %{"plan_version" => version, "agent_plan_cursor" => cursor}
      when version == run.plan_version and is_integer(cursor) and cursor >= 0 ->
        %{agent_plan_cursor: cursor}

      _ ->
        %{}
    end
  end

  defp checkpoint_plan_navigation(_run, _task, _stale_reason), do: %{}

  defp restore_authoring_transcript(recovered, record, task) do
    case AuthoringCheckpoint.restore(record, task.checkpoint_data || %{}) do
      {:ok, nil, :none} ->
        Map.put(recovered, :authoring_history, %{status: :missing})

      {:ok, transcript, source} ->
        recovered
        |> Map.put(:authoring_transcript, transcript)
        |> Map.update!(:stage_state, &Map.put(&1, :judgment_transcript, transcript))
        |> Map.put(:authoring_history, %{
          status: :available,
          source: source,
          format_version: AuthoringCheckpoint.format_version()
        })

      {:partial, reason} ->
        recovered
        |> Map.put(:authoring_transcript_error, reason)
        |> Map.put(:authoring_history, %{status: :partial, reason: reason})

      {:error, reason} ->
        recovered
        |> Map.put(:authoring_transcript_error, reason)
        |> Map.put(:authoring_history, %{status: :invalid, reason: reason})
    end
  end

  defp stale_recovery_reason(record, task, opts) do
    forced = Map.get(opts, :force_stale, false)
    runtime_live? = Map.get(opts, :runtime_live?, false)
    ref_reason = stale_ref_mismatch_reason(record, opts)
    checkpoint_reason = stale_checkpoint_version_reason(task)
    fact_reason = stale_fact_revision_reason(task, opts)
    version_reason = stale_version_mismatch_reason(record, task, opts)

    cond do
      forced ->
        "forced_stale_recovery"

      is_binary(ref_reason) ->
        ref_reason

      is_binary(checkpoint_reason) ->
        checkpoint_reason

      is_binary(fact_reason) ->
        fact_reason

      is_binary(version_reason) ->
        version_reason

      not runtime_live? ->
        "durable_runtime_not_live"

      true ->
        nil
    end
  end

  defp stale_ref_mismatch_reason(record, opts) do
    cond do
      ref_mismatch?(Map.get(opts, :requested_work_id), record.work_id) ->
        "work_ref_mismatch"

      ref_mismatch?(Map.get(opts, :requested_session_id), record.session_id) ->
        "session_ref_mismatch"

      true ->
        nil
    end
  end

  defp stale_checkpoint_version_reason(task) do
    task_run = task.checkpoint_data && task.checkpoint_data["agent_run"]

    case task_run && task_run["checkpoint_version"] do
      version when version in [2, 3] -> nil
      nil -> "checkpoint_version_missing"
      _other -> "checkpoint_version_mismatch"
    end
  end

  defp stale_fact_revision_reason(task, opts) do
    task_run = (task.checkpoint_data && task.checkpoint_data["agent_run"]) || %{}

    cond do
      version_mismatch?(Map.get(opts, :work_revision), Map.get(task_run, "work_revision")) ->
        "work_revision_mismatch"

      version_mismatch?(Map.get(opts, :target_revision), Map.get(task_run, "target_revision")) ->
        "target_revision_mismatch"

      target_ref_missing?(Map.get(task_run, "target_revision_ref"), opts) ->
        "target_ref_missing"

      true ->
        nil
    end
  end

  defp stale_version_mismatch_reason(record, task, opts) do
    record_goal_version = record_goal_version(record)
    task_run = task.checkpoint_data && task.checkpoint_data["agent_run"]

    cond do
      version_mismatch?(Map.get(opts, :goal_version), record_goal_version) ->
        "goal_version_mismatch"

      version_mismatch?(task_run && task_run["goal_version"], record_goal_version) ->
        "checkpoint_goal_version_mismatch"

      version_mismatch?(task_run && task_run["plan_version"], record.plan_version) ->
        "checkpoint_plan_version_mismatch"

      true ->
        nil
    end
  end

  defp mark_stale_recovery(run, task, failure_ref) do
    run = %{run | status: :awaiting_author, phase: :stopped, failure_ref: failure_ref}
    consumed_budget = AgentRunPersistence.json_safe(run.consumed_budget)

    {:ok, _record} =
      AgentRunLog.upsert_run(%{
        id: run.run_id,
        status: "awaiting_author",
        phase: "stopped",
        consumed_budget: consumed_budget,
        failure_ref: failure_ref
      })

    {:ok, task} =
      LongRunTaskLog.update(task, %{
        status: Status.paused(),
        phase: TaskPhase.checkpoint(),
        consumed_budget: consumed_budget,
        checkpoint_data:
          Map.merge(task.checkpoint_data || %{}, %{
            "stale_resume" => true,
            "stale_reason" => failure_ref,
            "step" => stale_step_text(failure_ref),
            "agent_run" =>
              Map.merge((task.checkpoint_data || %{})["agent_run"] || %{}, %{
                "status" => "awaiting_author",
                "phase" => "stopped",
                "consumed_budget" => consumed_budget,
                "stale_resume" => true,
                "stale_reason" => failure_ref
              })
          })
      })

    {run, task}
  end

  defp offline_recovery_event(run, task) do
    events = AgentRunLog.list_events(run.run_id)
    opts = [runtime_live?: false]
    reasons = recovery_reason_codes(task, opts)
    payload = recovery_payload(run, opts)

    case List.last(events) do
      %{event_type: "run_resumed", reason_codes: ^reasons, payload: stored} = event ->
        if stored == AgentRunPersistence.json_safe(payload) do
          {:ok, recovered} =
            AgentEvent.new(%{
              event_id: event.id,
              run_ref: event.run_id,
              step_ref: event.step_id,
              sequence: event.sequence,
              event_type: event.event_type,
              visibility: event.visibility,
              summary: event.summary,
              reason_codes: event.reason_codes,
              refs: event.refs,
              payload: payload,
              emitted_at: event.inserted_at
            })

          recovered
        else
          record_offline_recovery(run, task, events, opts)
        end

      _other ->
        record_offline_recovery(run, task, events, opts)
    end
  end

  defp record_offline_recovery(run, task, events, opts) do
    events =
      case AgentEvent.latest_round(events) do
        {"started", _anchor} ->
          events ++ [record_recovery_event(run, task, :awaiting_author, events, opts)]

        _other ->
          events
      end

    record_recovery_event(run, task, :run_resumed, events, opts)
  end

  defp recovery_event(run, task, opts) do
    record_recovery_event(run, task, :run_resumed, AgentRunLog.list_events(run.run_id), opts)
  end

  defp recovery_payload(run, opts) do
    %{
      long_run_task_ref: run.long_run_task_ref,
      runtime_live: Keyword.get(opts, :runtime_live?, false),
      goal_version: run.goal.version
    }
  end

  defp record_recovery_event(run, task, type, events, opts) do
    sequence =
      case List.last(events) do
        nil -> 1
        event -> event.sequence + 1
      end

    reasons = recovery_reason_codes(task, opts)

    payload =
      AgentEvent.round_payload(
        type,
        sequence,
        reasons,
        recovery_payload(run, opts),
        events,
        run.goal.version
      )

    {:ok, event} =
      AgentEvent.new(%{
        event_id: "evt_#{run.run_id}_recovered_#{sequence}",
        run_ref: run.run_id,
        step_ref: run.current_step_ref,
        sequence: sequence,
        event_type: type,
        visibility: :author,
        summary: recovery_summary(task),
        reason_codes: reasons,
        refs: [run.long_run_task_ref],
        payload: payload,
        emitted_at: DateTime.utc_now()
      })

    {:ok, _record} = AgentRunLog.insert_event(AgentRunPersistence.event_attrs(event))
    event
  end

  defp recovery_summary(%{checkpoint_data: %{"stale_resume" => true}}),
    do: "已恢复 AgentRun 检查点，但状态已过期，等待作者确认。"

  defp recovery_summary(_task), do: "已恢复 AgentRun 检查点。"

  defp recovery_reason_codes(
         %{checkpoint_data: %{"stale_resume" => true, "stale_reason" => reason}},
         opts
       ) do
    ["durable_recovered", "stale_resume", runtime_reason(opts), nonblank(reason)]
    |> Enum.reject(&is_nil/1)
  end

  defp recovery_reason_codes(_task, opts) do
    ["durable_recovered", runtime_reason(opts)]
    |> Enum.reject(&is_nil/1)
  end

  defp runtime_reason(opts) do
    if Keyword.get(opts, :runtime_live?, false), do: "runtime_live", else: "runtime_not_live"
  end

  defp stale_step_text("durable_runtime_not_live"),
    do: "后端运行进程已不存在，已从检查点恢复并等待作者确认"

  defp stale_step_text("goal_version_mismatch"),
    do: "恢复目标版本已变化，等待作者确认"

  defp stale_step_text("checkpoint_goal_version_mismatch"),
    do: "检查点目标版本与运行记录不一致，等待作者确认"

  defp stale_step_text("checkpoint_version_missing"),
    do: "恢复检查点缺少版本信息，等待作者确认"

  defp stale_step_text("checkpoint_version_mismatch"),
    do: "恢复检查点版本与当前运行语义不一致，等待作者确认"

  defp stale_step_text("work_revision_mismatch"),
    do: "恢复时作品事实版本已变化，等待作者确认"

  defp stale_step_text("target_revision_mismatch"),
    do: "恢复目标版本已变化，等待作者确认"

  defp stale_step_text("target_ref_missing"),
    do: "恢复目标已不存在，等待作者确认"

  defp stale_step_text("forced_stale_recovery"),
    do: "恢复状态需要作者重新确认"

  defp stale_step_text("work_ref_mismatch"),
    do: "恢复目标作品与运行记录不一致，等待作者确认"

  defp stale_step_text("session_ref_mismatch"),
    do: "恢复目标会话与运行记录不一致，等待作者确认"

  defp stale_step_text(_reason), do: "恢复状态已过期，等待作者确认"

  defp record_goal_version(%{goal_version: version}) when is_integer(version), do: version

  defp record_goal_version(%{goal: %{"version" => version}}) when is_integer(version),
    do: version

  defp record_goal_version(%{goal: %{version: version}}) when is_integer(version), do: version
  defp record_goal_version(_record), do: nil

  defp version_mismatch?(expected, actual) do
    case {integer_value(expected), integer_value(actual)} do
      {expected_int, actual_int} when is_integer(expected_int) and is_integer(actual_int) ->
        expected_int != actual_int

      _other ->
        false
    end
  end

  defp target_ref_missing?(target_ref, opts) do
    target_ref = nonblank(target_ref)

    cond do
      is_nil(target_ref) ->
        false

      Map.has_key?(opts, :target_ref_exists?) ->
        Map.get(opts, :target_ref_exists?) == false

      is_list(Map.get(opts, :available_target_refs)) ->
        target_ref not in Map.get(opts, :available_target_refs)

      true ->
        false
    end
  end

  defp integer_value(value) when is_integer(value), do: value

  defp integer_value(value) when is_binary(value) do
    case Integer.parse(value) do
      {parsed, ""} -> parsed
      _other -> nil
    end
  end

  defp integer_value(_value), do: nil

  defp ref_mismatch?(expected, actual)
       when is_binary(expected) and expected != "" and is_binary(actual) and actual != "",
       do: expected != actual

  defp ref_mismatch?(_expected, _actual), do: false

  defp nonblank(value) when is_binary(value) do
    if String.trim(value) == "", do: nil, else: value
  end

  defp nonblank(_value), do: nil
end

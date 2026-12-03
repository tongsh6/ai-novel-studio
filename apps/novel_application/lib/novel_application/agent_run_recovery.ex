defmodule NovelApplication.AgentRunRecovery do
  @moduledoc """
  Durable AgentRun 恢复编排：核对当前记录、checkpoint 与实际资源账，并经既有
  持久事务收口离线恢复；不拥有新的执行进程、预算或 canonical 历史。
  AgentRunService 仍负责入口作用域和 live owner 查找。
  """

  alias NovelApplication.{
    AgentRunBudget,
    AgentRunPersistence,
    AgentRunRecoveryPolicy,
    AuthoringCheckpoint
  }

  alias NovelCommon.Contracts.AgentEvent
  alias NovelFoundation.Enums.{Status, TaskPhase}
  alias NovelPersistence.{AgentRunLog, LongRunTaskLog}

  @terminal_run_statuses ["completed", "cancelled", "failed"]

  @doc "Live recovery is invoked only by the current Server in its command sequence."
  def live(state, opts) do
    case AgentRunLog.transaction(fn -> reconcile_live(state, opts) end) do
      {:ok, recovered} -> {:ok, recovered}
      {:error, reason} when is_atom(reason) -> {:error, reason}
      {:error, _reason} -> {:error, :durable_recovery_unavailable}
    end
  end

  defp reconcile_live(%{run: run} = state, opts) do
    with true <- run.run_mode == :durable,
         true <- run.status not in [:completed, :cancelled, :failed],
         %{} = record <- AgentRunLog.get_run(run.run_id),
         true <- live_binding?(run, record),
         %{} = task <- LongRunTaskLog.get(run.long_run_task_ref),
         {:ok, run, usage} <- AgentRunBudget.reconcile_provider_usage(run) do
      record = %{record | goal_version: run.goal.version, plan_version: run.plan_version}

      reason =
        state.recovery_hold ||
          AgentRunRecoveryPolicy.reason(record, task, Map.put(opts, :runtime_live?, true))

      reason = reason || retained_stale_reason(state)
      finish_live(%{state | run: run}, task, reason, usage)
    else
      {:error, _reason} = error -> error
      _other -> {:error, :durable_recovery_unavailable}
    end
  end

  defp live_binding?(run, record) do
    record.run_mode == "durable" and
      Map.take(record, [:work_id, :session_id, :long_run_task_ref]) ==
        Map.take(run, [:work_id, :session_id, :long_run_task_ref])
  end

  defp retained_stale_reason(%{
         run: %{status: :awaiting_author, failure_ref: reason},
         events: events
       })
       when is_binary(reason) do
    case Enum.find(Enum.reverse(events), &(&1.event_type == :awaiting_author)) do
      %{reason_codes: codes} -> if "stale_resume" in codes and reason in codes, do: reason
      _ -> nil
    end
  end

  defp retained_stale_reason(_state), do: nil

  defp finish_live(
         %{run: %{interrupt_state: %{status: :cancel_requested}}},
         _task,
         _reason,
         _usage
       ),
       do: {:error, :durable_recovery_pending_interrupt}

  defp finish_live(state, task, reason, usage) do
    {next, type, task_view} = prepare_live(state, task, reason)
    {next, event} = append_live_event(next, task_view, type)

    with {:ok, snapshot} <- AgentRunPersistence.snapshot(next.run, next, :delivery),
         snapshot <- annotate_live_checkpoint(snapshot, next, reason),
         {:ok, _} <- AgentRunPersistence.commit(snapshot),
         %{} = task <- LongRunTaskLog.get(next.run.long_run_task_ref) do
      {:ok, {next, event, task, usage}}
    else
      {:error, _reason} = error -> error
      _other -> {:error, :durable_recovery_unavailable}
    end
  end

  defp prepare_live(state, task, nil), do: {state, :run_resumed, task}

  defp prepare_live(%{current_task_ref: ref} = state, task, reason) when not is_nil(ref) do
    run = %{
      state.run
      | status: :pausing,
        interrupt_state: %{
          status: :pause_requested,
          requested_at: DateTime.utc_now() |> DateTime.to_iso8601()
        }
    }

    {%{state | run: run, recovery_hold: reason}, :interrupt_requested, task}
  end

  defp prepare_live(state, task, reason) do
    run = %{
      state.run
      | status: :awaiting_author,
        phase: :stopped,
        failure_ref: reason,
        interrupt_state: %{status: :none, requested_at: nil}
    }

    next = %{state | run: run, recovery_hold: nil, final_turn_result: nil}
    task_view = %{task | checkpoint_data: stale_checkpoint(task.checkpoint_data, run, reason)}

    next =
      if state.run.status != :awaiting_author or state.run.failure_ref != reason or
           match?({"started", _}, AgentEvent.latest_round(state.events)) do
        {stopped, _} = append_live_event(next, task_view, :awaiting_author)
        stopped
      else
        next
      end

    {next, :run_resumed, task_view}
  end

  defp append_live_event(state, task, type) do
    event = build_recovery_event(state.run, task, type, state.events, runtime_live?: true)

    event =
      if type == :interrupt_requested do
        %{
          event
          | summary: "恢复发现状态已过期，正在等待当前执行到达安全点。",
            reason_codes: ["stale_recovery_requested", state.recovery_hold]
        }
      else
        event
      end

    case List.last(state.events) do
      %{event_type: ^type, reason_codes: reasons, payload: payload} = previous
      when reasons == event.reason_codes and payload == event.payload ->
        {state, previous}

      _other ->
        {%{state | events: state.events ++ [event], event_sequence: event.sequence}, event}
    end
  end

  defp annotate_live_checkpoint(snapshot, %{run: %{status: :awaiting_author} = run}, reason)
       when is_binary(reason) do
    update_in(
      snapshot,
      [:checkpoint, :attrs, :checkpoint_data],
      &stale_checkpoint(&1, run, reason)
    )
  end

  defp annotate_live_checkpoint(snapshot, _state, _reason), do: snapshot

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
      stale_reason =
        AgentRunRecoveryPolicy.reason(fresh, task, Map.put(opts, :runtime_live?, false))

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
    checkpoint = get_in(task.checkpoint_data || %{}, ["agent_run"]) || %{}

    with %{"plan_version" => version} when version == run.plan_version <- checkpoint,
         cursor when is_integer(cursor) <-
           NovelApplication.AgenticNextStepPlanner.checkpoint_cursor(run, checkpoint) do
      %{agent_plan_cursor: cursor}
    else
      _ -> %{}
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
        checkpoint_data: stale_checkpoint(task.checkpoint_data, run, failure_ref)
      })

    {run, task}
  end

  defp stale_checkpoint(data, run, reason) do
    data = data || %{}

    Map.merge(data, %{
      "stale_resume" => true,
      "stale_reason" => reason,
      "step" => AgentRunRecoveryPolicy.label(reason),
      "agent_run" =>
        Map.merge(data["agent_run"] || %{}, %{
          "status" => "awaiting_author",
          "phase" => "stopped",
          "consumed_budget" => AgentRunPersistence.json_safe(run.consumed_budget),
          "stale_resume" => true,
          "stale_reason" => reason
        })
    })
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

  defp recovery_payload(run, opts) do
    %{
      long_run_task_ref: run.long_run_task_ref,
      runtime_live: Keyword.get(opts, :runtime_live?, false),
      goal_version: run.goal.version
    }
  end

  defp record_recovery_event(run, task, type, events, opts) do
    event = build_recovery_event(run, task, type, events, opts)
    {:ok, _record} = AgentRunLog.insert_event(AgentRunPersistence.event_attrs(event))
    event
  end

  defp build_recovery_event(run, task, type, events, opts) do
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

    event
  end

  defp recovery_summary(%{checkpoint_data: %{"stale_resume" => true}}),
    do: "已恢复 AgentRun 检查点，但状态已过期，等待作者确认。"

  defp recovery_summary(_task), do: "已恢复 AgentRun 检查点。"

  defp recovery_reason_codes(
         %{checkpoint_data: %{"stale_resume" => true, "stale_reason" => reason}},
         opts
       ) do
    ["durable_recovered", "stale_resume", runtime_reason(opts), reason]
    |> Enum.reject(&is_nil/1)
  end

  defp recovery_reason_codes(_task, opts) do
    ["durable_recovered", runtime_reason(opts)]
    |> Enum.reject(&is_nil/1)
  end

  defp runtime_reason(opts) do
    if Keyword.get(opts, :runtime_live?, false), do: "runtime_live", else: "runtime_not_live"
  end
end

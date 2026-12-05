defmodule NovelApplication.AgentRunMaintenance do
  @moduledoc """
  AgentRun 安全点的维护任务编排。复用既有 task supervisor、会话选择器、
  Provider 执行和 checkpoint 提交；只负责何时开始、迟到结果判定及提交。
  Server 持有 task 身份与命令顺序，本模块不拥有进程或第二个 compactor。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelApplication.AgentRunFlows.AuthoringSession

  alias NovelApplication.{
    AgentRunBudget,
    AuthoringSessionHistory,
    CompactionRecord,
    ContextPressure,
    TranscriptCompaction,
    TranscriptCompactionSummary
  }

  alias NovelCommon.Contracts.ProviderRun
  alias NovelCommon.RequestIR
  alias NovelPersistence.ProviderRunLog

  @terminal_statuses [:completed, :cancelled, :failed]

  @doc """
  Inspect the actual prepared business request before admission. A candidate is
  not a committed checkpoint: this phase never writes history or calls a model.
  The current worker keeps ownership of the request and its uncommitted tail.
  """
  def preflight(%ProviderRun{} = initialized, %RequestIR{} = ir) do
    case ContextPressure.prepared(initialized) do
      :unavailable ->
        {:ok, %{}}

      {:ok, policy} ->
        facts = initialized.metadata.request_capacity
        receipt = preflight_candidate(policy, ir)

        {:ok,
         %{
           context_pressure: policy,
           maintenance_preflight: Map.put(receipt, :body_sha256, facts.body_sha256)
         }}

      {:error, _reason} = error ->
        error
    end
  end

  defp preflight_candidate(policy, ir) do
    cond do
      not enabled?() ->
        %{status: :disabled}

      policy.decision == :unverified ->
        %{status: :unverified}

      policy.decision in [:maintenance_due, :blocked] ->
        deterministic_candidate(ir)

      true ->
        %{status: :not_due}
    end
  end

  defp deterministic_candidate(ir) do
    case TranscriptCompaction.plan_maintenance(
           ir,
           Keyword.put(maintenance_options(), :deterministic_only, true)
         ) do
      {:ok, :nothing_to_compact} ->
        %{status: :no_deterministic_candidate}

      {:ok, %{covers: covers}} ->
        %{status: :deterministic_candidate, covered_counts: TranscriptCompaction.counts(covers)}

      {:error, _reason} ->
        %{status: :history_unavailable}
    end
  end

  @spec maybe_start(map()) :: map()
  def maybe_start(state) do
    if enabled?() and state.run.status not in @terminal_statuses and safe_point(state) == :ok and
         not is_nil(Map.get(state.stage_state, :judgment_transcript)) do
      case start(state, nil, :automatic) do
        {:noreply, next} ->
          next

        {:reply, {:ok, _receipt}, next} ->
          next

        {:reply, {:error, reason}, next} ->
          log_failure(next, reason)
          next
      end
    else
      state
    end
  end

  @spec start(map(), GenServer.from() | nil, :explicit | :automatic) ::
          {:noreply, map()} | {:reply, {:ok, map()} | {:error, term()}, map()}
  def start(state, from, mode) do
    with :ok <- safe_point(state),
         {:ok, pending} <- TranscriptCompactionSummary.pending_plan(state.run) do
      if pending do
        {reply, next} = compact_and_commit(state, pending)
        {:reply, reply, next}
      else
        start_new(state, from, mode)
      end
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  defp start_new(state, from, mode) do
    with {:ok, view} <- session_view(state),
         {:ok, plan} <- plan(view, mode, state.run) do
      case plan do
        :nothing_to_compact ->
          {:reply, {:ok, TranscriptCompaction.receipt(:nothing_to_compact)}, state}

        %{} ->
          start_plan(state, from, plan)
      end
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  defp safe_point(%{current_task_ref: ref}) when not is_nil(ref),
    do: {:error, :execution_in_progress}

  defp safe_point(state) do
    if interrupted?(state), do: {:error, :maintenance_interrupted}, else: :ok
  end

  defp start_plan(state, from, plan) do
    case require_discussion_capacity(state.run, plan) do
      :ok -> launch(state, from, plan)
      {:error, reason} -> {:reply, {:error, reason}, state}
    end
  end

  defp require_discussion_capacity(run, plan) do
    if Map.get(plan, :discussion_sources, []) == [] do
      :ok
    else
      case AgentRunBudget.provider_usage(run.run_id, run.budget) do
        {:ok, %{available: available}} when is_integer(available) and available > 0 -> :ok
        {:ok, _} -> {:error, :maintenance_provider_budget_exhausted}
        {:error, reason} -> {:error, reason}
      end
    end
  end

  defp launch(state, from, plan) do
    server = self()
    # 维护属于同一 run，但不是上一业务 step 的继续执行。
    snapshot = %{
      run: %{state.run | current_step_ref: nil},
      events: state.events,
      provider_cancellation_token: state.provider_cancellation_token,
      provider_admission: NovelApplication.AgentRunBudget.admission_callback(server, state.run)
    }

    dependency = state.provider_execution

    task =
      Task.Supervisor.async_nolink(NovelApplication.AgentStepTaskSupervisor, fn ->
        run = snapshot.run

        NovelTelemetry.LogContext.put_turn(
          run.workspace_id,
          run.work_id,
          run.parent_turn_ref,
          run.session_id
        )

        sink = NovelApplication.AgentEventPublisher.stage_sink(server, run, snapshot.events)

        TranscriptCompactionSummary.prepare(
          plan,
          Map.put(snapshot, :stage_sink, sink),
          dependency
        )
      end)

    owner = %{
      type: :transcript_maintenance,
      from: from,
      goal_version: state.run.goal.version,
      status: state.run.status
    }

    {:noreply,
     %{
       state
       | current_task_ref: task.ref,
         current_task_pid: task.pid,
         current_task_kind: owner
     }}
  end

  @spec finish(map(), map(), term()) :: {{:ok, map()} | {:error, term()}, map()}
  def finish(state, owner, {:ok, plan}) do
    if interrupted?(state) or state.run.goal.version != owner.goal_version or
         (state.run.status in @terminal_statuses and state.run.status != owner.status) do
      {{:error, :maintenance_stale}, state}
    else
      compact_and_commit(state, plan)
    end
  end

  def finish(state, _owner, {:error, reason}) do
    log_failure(state, reason)
    {{:error, reason}, state}
  end

  def finish(state, _owner, _result) do
    log_failure(state, :invalid_maintenance_result)
    {{:error, :invalid_maintenance_result}, state}
  end

  defp compact_and_commit(state, plan) do
    transcript = Map.get(state.stage_state, :judgment_transcript)

    with {:ok, compacted} <- AuthoringSession.compact(transcript, plan),
         next = %{
           state
           | stage_state:
               Map.merge(state.stage_state, AuthoringSession.transcript_state(compacted))
         },
         {:ok, receipt, committed} <- CompactionRecord.commit(next, plan, compacted) do
      {{:ok, receipt}, committed}
    else
      {:error, reason} ->
        log_failure(state, reason)
        {{:error, reason}, state}
    end
  end

  defp session_view(state) do
    case Map.get(state.stage_state, :judgment_transcript) do
      nil ->
        {:ok, nil}

      transcript ->
        with {:ok, history} <- AuthoringSessionHistory.fetch(state.run) do
          {:ok, AuthoringSessionHistory.compose(transcript, history)}
        end
    end
  end

  defp plan(view, :automatic, run) do
    if ContextPressure.maintenance_due?(run.run_id),
      do: plan_sources(view, maintenance_options(), run),
      else: {:ok, :nothing_to_compact}
  end

  defp plan(view, :explicit, run), do: plan_sources(view, [], run)

  defp plan_sources(view, opts, run) do
    with {:ok, owned} <-
           ProviderRunLog.operation_source_keys(run, TranscriptCompactionSummary.operation()) do
      TranscriptCompaction.plan_maintenance(view, Keyword.put(opts, :owned_source_keys, owned))
    end
  rescue
    _error in [DBConnection.ConnectionError, DBConnection.OwnershipError, Exqlite.Error] ->
      {:error, :provider_operation_history_unavailable}
  end

  defp maintenance_options do
    case Map.get(config(), :keep_recent_items) do
      keep when is_integer(keep) and keep >= 0 -> [keep_recent_items: keep]
      _ -> []
    end
  end

  defp enabled?, do: Map.get(config(), :enabled, true) == true

  defp config do
    case Application.get_env(:novel_application, :auto_maintenance, %{}) do
      config when is_list(config) -> Map.new(config)
      config when is_map(config) -> config
      _ -> %{}
    end
  end

  defp interrupted?(state),
    do: state.run.interrupt_state.status in [:pause_requested, :cancel_requested]

  defp log_failure(state, reason) do
    LogEmit.emit(:agent_run, :auto_maintenance, :error, %{
      run_id: state.run.run_id,
      reason: inspect(reason)
    })
  end
end

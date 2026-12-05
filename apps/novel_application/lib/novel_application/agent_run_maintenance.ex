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
    AuthoringTranscript,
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
  Runtime-owned preflight of the actual prepared request. Independent operations
  share capacity governance but never acquire session-maintenance ownership.
  """
  def preflight(%ProviderRun{} = initialized, %RequestIR{} = ir, %RequestIR{} = source, snapshot) do
    with :ok <- require_context_owner(source, snapshot) do
      case ContextPressure.prepared(initialized) do
        :unavailable ->
          {:ok, %{}}

        {:ok, policy} ->
          preflight_context(initialized, policy, ir, source, snapshot)

        {:error, _reason} = error ->
          error
      end
    end
  end

  defp require_context_owner(%RequestIR{context_scope: :operation}, _snapshot), do: :ok

  defp require_context_owner(%RequestIR{context_scope: :session, run: owner}, %{run: run}) do
    expected = RequestIR.run_envelope(run)
    keys = [:workspace_id, :work_id, :session_id, :run_id, :parent_turn_ref]

    if Map.take(owner, keys) == Map.take(expected, keys) and
         (is_nil(owner[:goal]) or owner[:goal] == expected[:goal]),
       do: :ok,
       else: {:error, :maintenance_owner_mismatch}
  end

  defp require_context_owner(_source, _snapshot), do: {:error, :maintenance_owner_unavailable}

  defp preflight_context(
         initialized,
         policy,
         _ir,
         %RequestIR{context_scope: :operation},
         _snapshot
       ),
       do: {:ok, preflight_metadata(initialized, policy, %{status: :not_applicable})}

  defp preflight_context(initialized, policy, ir, source, snapshot) do
    receipt = request_candidate(initialized, policy, ir, snapshot)

    case {receipt, Map.get(snapshot, :maintenance_commit)} do
      {{:error, _reason} = error, _commit} ->
        error

      {%{plan: _}, commit} when is_function(commit, 3) ->
        with {:ok, transcript} <- AuthoringTranscript.from_request_ir(source) do
          prepare_candidate(initialized, policy, receipt, ir, transcript, commit)
        end

      {%{plan: _}, _} ->
        {:ok, preflight_metadata(initialized, policy, %{status: :owner_unavailable})}

      _ ->
        {:ok, preflight_metadata(initialized, policy, receipt)}
    end
  end

  # Pending immutable responses take precedence over any new summary execution.
  # Only a real current owner with comparable measurements may attempt either.
  defp request_candidate(
         %{metadata: %{request_capacity: %{quality: :exact}}},
         policy,
         ir,
         snapshot
       ) do
    if enabled?() and is_function(Map.get(snapshot, :maintenance_commit), 3) do
      case TranscriptCompactionSummary.pending_plan(snapshot.run, :request_preflight) do
        {:ok, %{discussion: _} = plan} ->
          summary_receipt(plan, :recovered)

        {:ok, nil} ->
          new_candidate(policy, ir, snapshot)

        {:error, reason} ->
          summary_failure(reason)
      end
    else
      preflight_candidate(policy, ir)
    end
  end

  defp request_candidate(_initialized, policy, ir, _snapshot), do: preflight_candidate(policy, ir)

  defp new_candidate(policy, ir, snapshot) do
    case preflight_candidate(policy, ir) do
      %{status: :no_deterministic_candidate} -> necessary_summary(ir, snapshot)
      receipt -> receipt
    end
  end

  defp necessary_summary(ir, snapshot) do
    with {:ok, %{discussion_sources: [_ | _]} = plan} <-
           plan_sources(ir, maintenance_options(), snapshot.run),
         :ok <- require_preflight_capacity(snapshot.run),
         {:ok, prepared} <-
           TranscriptCompactionSummary.prepare(plan, snapshot, snapshot.maintenance_dependency) do
      summary_receipt(prepared, :summary)
    else
      {:ok, :nothing_to_compact} -> %{status: :no_deterministic_candidate}
      {:ok, _plan} -> %{status: :no_deterministic_candidate}
      {:error, reason} -> summary_failure(reason)
    end
  end

  defp require_preflight_capacity(run) do
    case AgentRunBudget.provider_usage(run.run_id, run.budget) do
      {:ok, %{available: available}} when is_integer(available) and available > 1 -> :ok
      {:ok, _usage} -> {:error, :maintenance_provider_budget_exhausted}
      {:error, reason} -> {:error, reason}
    end
  end

  defp summary_failure(reason)
       when reason in [
              :discussion_summary_source_mismatch,
              :discussion_summary_recovery_mismatch,
              :provider_scope_stale,
              :provider_task_not_current,
              :provider_run_interrupted,
              :provider_round_uncommitted,
              :cancelled
            ],
       do: {:error, reason}

  defp summary_failure(:maintenance_provider_budget_exhausted),
    do: %{status: :maintenance_provider_budget_exhausted}

  defp summary_failure(_reason), do: %{status: :summary_unavailable}

  defp summary_receipt(plan, kind),
    do: %{
      status: :summary_candidate,
      kind: kind,
      covered_counts: TranscriptCompaction.counts(plan.covers),
      plan: plan
    }

  defp prepare_candidate(
         %{metadata: %{request_capacity: %{quality: quality}}} = initialized,
         policy,
         %{plan: _},
         _ir,
         transcript,
         commit
       )
       when quality != :exact and is_map(transcript) and is_function(commit, 3),
       do: {:ok, preflight_metadata(initialized, policy, %{status: :unverified_reduction})}

  defp prepare_candidate(initialized, policy, %{plan: plan} = receipt, ir, transcript, commit)
       when is_map(transcript) and is_function(commit, 3) do
    with {:ok, compacted} <- AuthoringSession.compact(transcript, plan),
         {:ok, view} <- AuthoringTranscript.to_request_ir(compacted),
         true <- Enum.drop(view.messages, -1) == ir.messages,
         candidate = %{ir | messages: view.messages},
         :ok <- RequestIR.validate(candidate) do
      {:reprepare, candidate,
       fn measured ->
         select_candidate(initialized, measured, policy, receipt, transcript, candidate, commit)
       end}
    else
      _ -> {:ok, preflight_metadata(initialized, policy, %{status: :candidate_unavailable})}
    end
  end

  defp select_candidate(original, measured, policy, receipt, transcript, candidate, commit) do
    before = original.metadata.request_capacity
    after_count = measured.metadata.request_capacity

    case reduction(before, after_count) do
      :reduced ->
        case ContextPressure.prepared(measured) do
          {:ok, %{hard_status: :within_reported_limit} = next_policy} ->
            commit_candidate(
              original,
              measured,
              policy,
              next_policy,
              receipt,
              transcript,
              candidate,
              commit
            )

          _ ->
            {:use_original,
             preflight_metadata(original, policy, %{status: :insufficient_reduction})}
        end

      reason ->
        {:use_original, preflight_metadata(original, policy, %{status: reason})}
    end
  end

  defp reduction(before, after_count) do
    identity = [
      :provider,
      :model,
      :wire,
      :endpoint_sha256,
      :output_reserve,
      :context_window,
      :input_limit,
      :output_limit
    ]

    cond do
      before.quality != :exact or after_count.quality != :exact ->
        :unverified_reduction

      Map.take(before, identity) != Map.take(after_count, identity) ->
        :unverified_reduction

      before.body_sha256 == after_count.body_sha256 or
          after_count.input_tokens >= before.input_tokens ->
        :no_benefit

      true ->
        :reduced
    end
  end

  defp commit_candidate(
         original,
         measured,
         policy,
         next_policy,
         receipt,
         transcript,
         candidate,
         commit
       ) do
    case commit.(transcript, receipt.plan, candidate) do
      {:ok, _} ->
        before = original.metadata.request_capacity
        after_count = measured.metadata.request_capacity

        status =
          if is_integer(next_policy.maintenance_target) and
               after_count.input_tokens <= next_policy.maintenance_target,
             do: :compacted,
             else: :partially_compacted

        committed =
          receipt
          |> Map.put(:status, status)
          |> Map.put(:before_input_tokens, before.input_tokens)
          |> Map.put(:after_input_tokens, after_count.input_tokens)
          |> Map.put(:before_body_sha256, before.body_sha256)

        {:use_candidate, preflight_metadata(measured, next_policy, committed)}

      {:error, :checkpoint_persistence_failed} ->
        {:use_original, preflight_metadata(original, policy, %{status: :commit_failed})}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp preflight_metadata(initialized, policy, receipt) do
    facts = initialized.metadata.request_capacity

    %{
      context_pressure: policy,
      maintenance_preflight:
        receipt |> Map.delete(:plan) |> Map.put(:body_sha256, facts.body_sha256)
    }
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

  defp deterministic_plan(ir),
    do:
      TranscriptCompaction.plan_maintenance(
        ir,
        Keyword.put(maintenance_options(), :deterministic_only, true)
      )

  defp deterministic_candidate(ir) do
    case deterministic_plan(ir) do
      {:ok, :nothing_to_compact} ->
        %{status: :no_deterministic_candidate}

      {:ok, %{covers: covers} = plan} ->
        %{
          status: :deterministic_candidate,
          covered_counts: TranscriptCompaction.counts(covers),
          plan: plan
        }

      {:error, _reason} ->
        %{status: :history_unavailable}
    end
  end

  @doc "Commit only the measured candidate of the current worker, under the existing snapshot transaction."
  def commit_prepared(state, caller, expected, transcript, plan, %RequestIR{} = candidate) do
    with :ok <- AgentRunBudget.require_execution_owner(state, caller, expected),
         true <- enabled?() and state.run.phase == :executing,
         {:ok, ir} <- AuthoringTranscript.to_request_ir(transcript),
         :ok <- verify_prepared_plan(ir, plan, state.run),
         {:ok, compacted} <- AuthoringSession.compact(transcript, plan),
         {:ok, view} <- AuthoringTranscript.to_request_ir(compacted),
         true <- view.messages == candidate.messages and view.refs == candidate.refs,
         {:ok, run, _usage} <- AgentRunBudget.reconcile_provider_usage(state.run),
         segment = AuthoringSessionHistory.strip_request_history(compacted),
         next = %{
           state
           | run: run,
             stage_state: Map.merge(state.stage_state, AuthoringSession.transcript_state(segment))
         },
         {:ok, receipt, committed} <- CompactionRecord.commit(next, plan, segment, candidate) do
      {{:ok, receipt}, committed}
    else
      {:error, reason} -> {{:error, reason}, state}
      _ -> {{:error, :maintenance_stale}, state}
    end
  end

  # Discussion plans have already obtained a verified immutable response.
  # The same response/plan must still be the eligible pending owner at commit.
  defp verify_prepared_plan(_ir, %{discussion: _} = plan, run) do
    case TranscriptCompactionSummary.pending_plan(run, :request_preflight) do
      {:ok, %{} = pending} ->
        if RequestIR.json_value(plan) == RequestIR.json_value(pending),
          do: :ok,
          else: {:error, :maintenance_stale}

      {:ok, nil} ->
        {:error, :maintenance_stale}

      {:error, _reason} = error ->
        error
    end
  end

  defp verify_prepared_plan(ir, plan, _run) do
    case deterministic_plan(ir) do
      {:ok, ^plan} -> :ok
      {:error, _reason} = error -> error
      _ -> {:error, :maintenance_stale}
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

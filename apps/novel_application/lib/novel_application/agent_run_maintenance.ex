defmodule NovelApplication.AgentRunMaintenance do
  @moduledoc """
  统一请求前维护：由当前实际准备请求触发，复用真实容量、来源准入与
  checkpoint 原子事务。手动应用命令也通过同一准备/复量流程，只不派发业务模型。
  Server 持有 task 身份与命令顺序；不另建 Agent loop。
  """

  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider.Execution
  alias NovelApplication.AgentRunFlows.AuthoringSession

  alias NovelApplication.{
    AgentRunBudget,
    AuthoringSessionHistory,
    AuthoringTranscript,
    CompactionRecord,
    ContextPressure,
    ProviderActivityProjector,
    TranscriptCompaction,
    TranscriptCompactionSummary
  }

  alias NovelCommon.Contracts.ProviderRun
  alias NovelCommon.RequestIR
  alias NovelPersistence.ProviderRunLog

  @doc """
  Prepare actual supply from the application-owned source and bind its measured
  continuation. The canonical source does not become a Gateway parameter.
  """
  def prepare_execution(%RequestIR{} = source, %RequestIR{} = template, snapshot) do
    with :ok <- require_context_owner(source, snapshot),
         {source, template} = align_source(source, template),
         {:ok, request} <- RequestIR.select_supply(template) do
      {:ok, request, fn initialized -> preflight(initialized, template, source, snapshot) end}
    end
  end

  defp align_source(%RequestIR{context_scope: :session} = source, template) do
    messages = RequestIR.MessageCoverage.annotate(source.messages, source.run)
    {%{source | messages: messages}, %{template | messages: messages}}
  end

  defp align_source(source, template), do: {source, template}

  defp preflight(%ProviderRun{} = initialized, ir, source, snapshot) do
    case ContextPressure.prepared(initialized) do
      :unavailable ->
        {:ok, %{}}

      {:ok, policy} ->
        preflight_context(initialized, policy, ir, source, snapshot)

      {:error, _reason} = error ->
        error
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

  defp preflight_context(initialized, policy, ir, source, snapshot),
    do:
      maintain_request(initialized, policy, ir, %{
        source: source,
        snapshot: snapshot,
        progress: nil
      })

  # One maintenance loop owns selection, strict measured progress and commit.
  # A resumed request is already below neither its low target nor its hard
  # limit, even when its input has crossed back below the initial trigger.
  defp maintain_request(initialized, policy, ir, context) do
    selection_policy =
      if not is_nil(context.progress) or context.snapshot[:maintenance_only] == true,
        do: %{policy | decision: :maintenance_due},
        else: policy

    receipt = request_candidate(initialized, selection_policy, ir, context.snapshot)

    case {receipt, Map.get(context.snapshot, :maintenance_commit)} do
      {{:error, _reason} = error, _commit} ->
        error

      {%{plan: _}, commit} when is_function(commit, 3) ->
        with {:ok, transcript} <- AuthoringTranscript.from_request_ir(context.source) do
          prepare_candidate(initialized, policy, receipt, ir, transcript, context)
        end

      {%{plan: _}, _} ->
        {:ok, stopped_metadata(initialized, policy, context.progress, :owner_unavailable)}

      {%{status: status} = receipt, _} ->
        if context.progress,
          do: {:ok, stopped_metadata(initialized, policy, context.progress, status)},
          else: {:ok, preflight_metadata(initialized, policy, receipt)}
    end
  end

  defp request_candidate(
         %{metadata: %{request_capacity: %{quality: :exact} = facts}},
         policy,
         ir,
         snapshot
       ) do
    cond do
      not maintenance_enabled?(snapshot) ->
        %{status: :disabled}

      policy.decision not in [:maintenance_due, :blocked] ->
        preflight_candidate(policy, ir)

      not is_function(Map.get(snapshot, :maintenance_commit), 3) ->
        preflight_candidate(policy, ir)

      not reducible_capacity?(policy, facts) ->
        %{status: :unverified_reduction}

      true ->
        case TranscriptCompactionSummary.pending_plan(snapshot.run,
               accept?: &summary_worthwhile?(&1, policy, snapshot)
             ) do
          {:ok, %{discussion: _} = plan} ->
            summary_receipt(plan, :recovered)

          {:ok, nil} ->
            new_candidate(policy, ir, snapshot)

          {:error, reason} ->
            summary_failure(reason)
        end
    end
  end

  defp request_candidate(_initialized, policy, ir, snapshot) do
    if maintenance_enabled?(snapshot),
      do: preflight_candidate(policy, ir),
      else: %{status: :disabled}
  end

  # Reducing input cannot repair an invalid output reservation. A beneficial
  # intermediate candidate may still exceed the input limit, but may not dispatch.
  defp reducible_capacity?(%{hard_input_limit: limit}, facts)
       when is_integer(limit) and limit > 0 do
    is_integer(facts.output_reserve) and
      (is_nil(facts.output_limit) or facts.output_reserve <= facts.output_limit)
  end

  defp reducible_capacity?(_policy, _facts), do: false

  defp new_candidate(policy, ir, snapshot) do
    case preflight_candidate(policy, ir) do
      %{status: :no_deterministic_candidate} -> necessary_summary(policy, ir, snapshot)
      receipt -> receipt
    end
  end

  defp necessary_summary(policy, ir, snapshot) do
    with {:ok, %{discussion_sources: [_ | _]} = plan} <-
           plan_sources(ir, maintenance_options(), snapshot.run),
         true <- summary_worthwhile?(plan, policy, snapshot),
         :ok <- require_preflight_capacity(snapshot),
         {:ok, prepared} <-
           TranscriptCompactionSummary.prepare(plan, snapshot, snapshot.maintenance_dependency) do
      summary_receipt(prepared, :summary)
    else
      false -> %{status: :summary_not_worthwhile}
      {:ok, :nothing_to_compact} -> %{status: :no_deterministic_candidate}
      {:ok, _plan} -> %{status: :no_deterministic_candidate}
      {:error, reason} -> summary_failure(reason)
    end
  end

  # Soft pressure is optional maintenance, not a physical admission failure.
  # Compare only replaceable source text with mandatory checkpoint prose; the
  # complete work unit is summary input, not removable supply. This is a cheap
  # byte-based value screen, never a token bound or a hard-pressure prohibition.
  defp summary_worthwhile?(plan, %{hard_status: :within_reported_limit}, snapshot) do
    case {snapshot[:maintenance_only], TranscriptCompaction.counts(plan.covers)} do
      {explicit, %{tool_exchanges: 0, scope_updates: 0}} when explicit != true ->
        source_bytes =
          plan.discussion_sources
          |> RequestIR.Compaction.discussion_source_records()
          |> Enum.reduce(0, fn source, total -> total + byte_size(source.text) end)

        required_bytes =
          Enum.reduce(plan.omissions, byte_size(plan.summary), fn text, total ->
            total + byte_size(text)
          end)

        source_bytes > required_bytes

      _ ->
        true
    end
  end

  defp summary_worthwhile?(_plan, _policy, _snapshot), do: true

  defp require_preflight_capacity(%{run: run} = snapshot) do
    reserve = if snapshot[:maintenance_only], do: 0, else: 1

    case AgentRunBudget.provider_usage(run.run_id, run.budget) do
      {:ok, %{available: available}} when is_integer(available) and available > reserve -> :ok
      {:ok, _usage} -> {:error, :maintenance_provider_budget_exhausted}
      {:error, reason} -> {:error, reason}
    end
  end

  defp summary_failure(reason)
       when reason in [
              :discussion_summary_source_mismatch,
              :discussion_summary_recovery_mismatch,
              :unsupported_discussion_protocol,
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
         _transcript,
         context
       )
       when quality != :exact,
       do: {:ok, stopped_metadata(initialized, policy, context.progress, :unverified_reduction)}

  defp prepare_candidate(initialized, policy, %{plan: plan} = receipt, ir, transcript, context) do
    with {:ok, compacted} <- AuthoringSession.compact(transcript, plan),
         {:ok, view} <- AuthoringTranscript.to_request_ir(compacted),
         true <- Enum.drop(view.messages, -1) == ir.messages,
         candidate = %{ir | messages: view.messages},
         {:ok, request} <- RequestIR.select_supply(candidate) do
      {:reprepare, request,
       fn measured ->
         select_candidate(initialized, measured, policy, receipt, transcript, candidate, context)
       end}
    else
      _ -> {:ok, stopped_metadata(initialized, policy, context.progress, :candidate_unavailable)}
    end
  end

  defp select_candidate(original, measured, policy, receipt, transcript, candidate, context) do
    before = original.metadata.request_capacity
    after_count = measured.metadata.request_capacity

    case reduction(before, after_count) do
      :reduced ->
        with {:ok, %{hard_status: status} = next_policy} <- ContextPressure.prepared(measured),
             true <- status in [:within_reported_limit, :exceeded],
             true <- reducible_capacity?(next_policy, after_count) do
          commit_candidate(
            original,
            measured,
            policy,
            next_policy,
            receipt,
            transcript,
            candidate,
            context
          )
        else
          _ ->
            {:use_original,
             stopped_metadata(original, policy, context.progress, :insufficient_reduction)}
        end

      reason ->
        {:use_original, stopped_metadata(original, policy, context.progress, reason)}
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
         context
       ) do
    case context.snapshot.maintenance_commit.(transcript, receipt.plan, candidate) do
      {:ok, committed_messages} ->
        progress = committed_progress(original, measured, next_policy, receipt, context.progress)
        metadata = preflight_metadata(measured, next_policy, progress)

        continue_after_commit(
          candidate,
          next_policy,
          progress,
          metadata,
          context,
          committed_messages
        )

      {:error, :checkpoint_persistence_failed} ->
        {:use_original, stopped_metadata(original, policy, context.progress, :commit_failed)}

      {:error, reason} ->
        {:error, reason}
    end
  end

  defp committed_progress(original, measured, policy, receipt, previous) do
    before = original.metadata.request_capacity
    after_count = measured.metadata.request_capacity
    previous = previous || %{}

    reached? =
      policy.hard_status == :within_reported_limit and
        (not is_integer(policy.maintenance_target) or
           after_count.input_tokens <= policy.maintenance_target)

    counts =
      Map.merge(Map.get(previous, :covered_counts, %{}), receipt.covered_counts, fn _, a, b ->
        a + b
      end)

    receipt
    |> Map.delete(:plan)
    |> Map.merge(%{
      status: if(reached?, do: :compacted, else: :partially_compacted),
      before_input_tokens: Map.get(previous, :before_input_tokens, before.input_tokens),
      before_body_sha256: Map.get(previous, :before_body_sha256, before.body_sha256),
      after_input_tokens: after_count.input_tokens,
      covered_counts: counts,
      iterations: Map.get(previous, :iterations, 0) + 1
    })
  end

  defp continue_after_commit(
         _candidate,
         _policy,
         %{status: :compacted},
         metadata,
         _context,
         committed_messages
       ),
       do: {:use_candidate, metadata, committed_messages}

  defp continue_after_commit(candidate, policy, progress, metadata, context, committed_messages) do
    next = %{
      context
      | progress: progress,
        source: RequestIR.append_committed_messages(context.source, committed_messages)
    }

    {:continue_candidate, metadata, committed_messages,
     fn initialized -> maintain_request(initialized, policy, candidate, next) end}
  end

  defp stopped_metadata(initialized, policy, nil, reason),
    do: preflight_metadata(initialized, policy, %{status: reason})

  defp stopped_metadata(initialized, policy, progress, reason),
    do: preflight_metadata(initialized, policy, Map.put(progress, :stop_reason, reason))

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
    with :ok <- AgentRunBudget.require_maintenance_owner(state, caller, expected),
         true <- state.current_task_kind.type == :transcript_maintenance or enabled?(),
         {:ok, ir} <- AuthoringTranscript.to_request_ir(transcript),
         :ok <- verify_prepared_plan(ir, plan, state.run),
         {:ok, compacted} <- AuthoringSession.compact(transcript, plan),
         {:ok, view} <- AuthoringTranscript.to_request_ir(compacted),
         true <- view.messages == candidate.messages and view.refs == candidate.refs,
         [%{role: "checkpoint"} = checkpoint] <- Enum.drop(view.messages, length(ir.messages)),
         {:ok, run, _usage} <- AgentRunBudget.reconcile_provider_usage(state.run),
         segment = AuthoringSessionHistory.strip_request_history(compacted),
         next = %{
           state
           | run: run,
             stage_state: Map.merge(state.stage_state, AuthoringSession.transcript_state(segment))
         },
         {:ok, _receipt, committed} <- CompactionRecord.commit(next, plan, segment, candidate) do
      {{:ok, [checkpoint]}, committed}
    else
      {:error, reason} -> {{:error, reason}, state}
      _ -> {{:error, :maintenance_stale}, state}
    end
  end

  # Discussion plans have already obtained a verified immutable response.
  # The same response/plan must still be the eligible pending owner at commit.
  defp verify_prepared_plan(_ir, %{discussion: %{provider_run_ref: ref}} = plan, run) do
    case TranscriptCompactionSummary.pending_plan(run, provider_run_ref: ref) do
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

  @doc "Internal explicit maintenance uses the same measured request and stops before business dispatch."
  def start(state, from, :explicit) do
    with :ok <- safe_point(state),
         {:ok, %{} = transcript} <- session_view(state),
         {:ok, ir} <- AuthoringTranscript.to_request_ir(transcript),
         %Execution{gateway_opts: opts} when is_list(opts) <- state.provider_execution do
      launch(state, from, ir)
    else
      {:error, reason} -> {:reply, {:error, reason}, state}
      _ -> {:reply, {:error, :maintenance_capacity_unverified}, state}
    end
  end

  defp safe_point(%{current_task_ref: ref}) when not is_nil(ref),
    do: {:error, :execution_in_progress}

  defp safe_point(state) do
    if interrupted?(state), do: {:error, :maintenance_interrupted}, else: :ok
  end

  defp launch(state, from, ir) do
    server = self()
    expected = state.run

    snapshot = %{
      run: %{expected | current_step_ref: nil},
      events: state.events,
      provider_cancellation_token: state.provider_cancellation_token,
      provider_admission: AgentRunBudget.admission_callback(server, expected),
      maintenance_only: true,
      maintenance_commit: fn transcript, plan, candidate ->
        GenServer.call(
          server,
          {:commit_request_maintenance, expected, transcript, plan, candidate},
          :infinity
        )
      end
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

        dependency
        |> ProviderActivityProjector.with_stage_sink(Map.put(snapshot, :stage_sink, sink),
          purpose: :other
        )
        |> Execution.execute(ir)
        |> explicit_receipt(ir)
      end)

    owner = %{
      type: :transcript_maintenance,
      from: from,
      goal_version: expected.goal.version,
      status: expected.status
    }

    {:noreply,
     %{state | current_task_ref: task.ref, current_task_pid: task.pid, current_task_kind: owner}}
  end

  defp explicit_receipt(
         {:error, %{error: %{reason: reason}, provider_run: run}} = execution,
         source
       )
       when reason in [:maintenance_only, :context_capacity_exceeded] do
    case Map.get(run.metadata, :maintenance_preflight) do
      %{iterations: iterations, covered_counts: counts} when iterations > 0 ->
        messages = Execution.committed_messages(execution)
        committed = RequestIR.append_committed_messages(source, messages)

        with {:ok, transcript} <- AuthoringTranscript.from_request_ir(committed),
             %{blocks: [block]} <- List.last(messages) do
          {:ok, Map.put(CompactionRecord.receipt(block, transcript), :covered_counts, counts)}
        else
          _ -> {:error, :maintenance_receipt_unavailable}
        end

      %{status: :no_deterministic_candidate} ->
        {:ok, TranscriptCompaction.receipt(:nothing_to_compact)}

      %{status: :no_benefit} ->
        {:ok, %{compacted: false, reason: :no_benefit}}

      %{status: :commit_failed} ->
        {:error, :checkpoint_persistence_failed}

      %{status: :maintenance_provider_budget_exhausted} ->
        {:error, :maintenance_provider_budget_exhausted}

      _ ->
        {:error, :maintenance_capacity_unverified}
    end
  end

  defp explicit_receipt({:error, %{error: %{reason: reason}}}, _source), do: {:error, reason}
  defp explicit_receipt({:error, %{error: error}}, _source), do: {:error, error}
  defp explicit_receipt(_result, _source), do: {:error, :invalid_maintenance_result}

  @spec finish(map(), map(), term()) :: {{:ok, map()} | {:error, term()}, map()}
  def finish(state, owner, {:ok, receipt}) do
    if interrupted?(state) or state.run.goal.version != owner.goal_version or
         state.run.status != owner.status,
       do: {{:error, :maintenance_stale}, state},
       else: {{:ok, receipt}, state}
  end

  def finish(state, _owner, {:error, reason}) do
    log_failure(state, reason)
    {{:error, reason}, state}
  end

  def finish(state, _owner, _result) do
    log_failure(state, :invalid_maintenance_result)
    {{:error, :invalid_maintenance_result}, state}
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

  defp maintenance_enabled?(snapshot), do: snapshot[:maintenance_only] == true or enabled?()

  defp enabled?, do: Map.get(config(), :enabled, true) == true

  defp config do
    case Application.get_env(:novel_application, :auto_maintenance, %{}) do
      config when is_list(config) -> Map.new(config)
      config when is_map(config) -> config
      _ -> %{}
    end
  end

  defp interrupted?(state),
    do:
      state.run.interrupt_state.status == :cancel_requested or
        not is_nil(Map.get(state, :recovery_hold))

  defp log_failure(state, reason) do
    LogEmit.emit(:agent_run, :auto_maintenance, :error, %{
      run_id: state.run.run_id,
      reason: inspect(reason)
    })
  end
end

defmodule NovelAgent.Provider.Execution do
  @moduledoc """
  Execute the application's explicitly selected request through the actual Gateway,
  retaining the adopted request, committed history and execution facts.
  """

  alias NovelAgent.Provider
  alias NovelAgent.Provider.CancellationToken
  alias NovelAgent.Provider.Gateway
  alias NovelAgent.Provider.InferenceParams
  alias NovelCommon.Contracts.ProviderRun
  alias NovelCommon.RequestIR

  @type execution_result :: Gateway.execution_result()

  @doc "Execute one selected request. Application preparation has already completed."
  @spec execute(Provider.request_ir(), keyword()) :: execution_result()
  def execute(request, opts \\ [])

  def execute(%RequestIR{supply: %{}} = request, opts) when is_list(opts) do
    model = Keyword.get(opts, :model)
    params = Keyword.get(opts, :params, InferenceParams.new())
    gateway_opts = Keyword.drop(opts, [:model, :params])

    execute_attempt(request, model, params, gateway_opts, MapSet.new())
  end

  def execute(%RequestIR{supply: nil}, _opts),
    do: {:error, %{error: %{type: :provider_execution_not_admitted, reason: :unselected_request}}}

  defp execute_attempt(prompt, model, params, opts, seen, progress \\ {nil, []}) do
    {status, facts} = execution = Gateway.execute(prompt, model, params, opts)
    {previous, committed} = progress
    maintained = Map.get(facts, :actual_request, previous)
    messages = committed ++ committed_messages(execution)

    case retry_candidate(execution, opts, seen) do
      {:retry, owner_refs, evidence} ->
        next_opts =
          opts
          |> Keyword.drop([:provider_run_id, :provider_call_ref])
          |> Keyword.put(:owner_refs, owner_refs)

        # A committed checkpoint is part of this logical request, including
        # retries and failures. Do not replay its original maintenance callback.
        next_opts =
          if maintained, do: Keyword.delete(next_opts, :request_preflight), else: next_opts

        execute_attempt(
          maintained || prompt,
          model,
          params,
          next_opts,
          MapSet.put(seen, evidence),
          {maintained, messages}
        )

      :stop ->
        {status,
         Map.merge(facts, %{actual_request: maintained || prompt, committed_messages: messages})}
    end
  end

  # A retry is a new physical attempt, not a new semantic request. Source-owned
  # maintenance operations keep their own admission policy.
  defp retry_candidate(
         {:error,
          %{provider_run: %ProviderRun{status: :failed} = run, error: error, events: events}},
         opts,
         seen
       ) do
    refs = run.owner_refs
    evidence = ProviderRun.retry_evidence(error, events)

    if is_function(Keyword.get(opts, :execution_admission), 1) and
         refs[:runtime_admission] == "agent_run" and
         is_binary(refs[:logical_step_ref]) and is_integer(refs[:attempt_index]) and
         not CancellationToken.cancelled?(Keyword.get(opts, :cancellation_token)) and
         not is_nil(evidence) and not MapSet.member?(seen, evidence) do
      next_refs =
        refs
        |> Map.put(:attempt_index, refs.attempt_index + 1)
        |> Map.put(:previous_attempt_ref, run.provider_run_id)

      {:retry, next_refs, evidence}
    else
      :stop
    end
  end

  defp retry_candidate(_execution, _opts, _seen), do: :stop

  defp committed_messages({_status, %{committed_messages: messages}}), do: messages
  defp committed_messages(_execution), do: []
end

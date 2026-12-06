defmodule NovelAgent.Provider.Execution do
  @moduledoc """
  Provider execution dependency boundary.

  Callers use the same execution dependency for the canonical source and its
  selected request. Full execution facts retain the actual adopted request;
  the final-only projection is reserved for independent operations and
  injected result seams that do not own session maintenance.
  """

  alias NovelAgent.Provider
  alias NovelAgent.Provider.CancellationToken
  alias NovelAgent.Provider.Gateway
  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Provider.Result
  alias NovelCommon.Contracts.{ProviderEvent, ProviderOutput, ProviderRun}
  alias NovelCommon.RequestIR

  defstruct [
    :result_fn,
    :execute_fn,
    :purpose,
    :route_hint,
    :gateway_opts,
    :cancellation_token,
    metadata: %{}
  ]

  @type execution_result :: Gateway.execution_result()
  @type result :: {:ok, Result.t()} | {:error, map()}

  # 注入 result_fn 的兼容返回契约：生产路径（dependency/1 构造）返回统一 result()；
  # 测试替身与兼容旧 adapter 注入的 result_fn 还可能返回裸 content map、纯文本等形态，
  # 由 synthesize_execution_result/2 在统一 provider execution 收口时归一化。此处按
  # 真实注入边界声明，避免消费方把兼容分支误判为死代码/不可达 guard。
  @type raw_result :: {:ok, term()} | {:error, term()}
  @type result_fun :: (Provider.request_ir() -> raw_result())
  @type execute_fun :: (Provider.request_ir() -> execution_result())

  @type t :: %__MODULE__{
          result_fn: result_fun(),
          execute_fn: execute_fun(),
          purpose: atom() | nil,
          route_hint: atom() | nil,
          gateway_opts: keyword() | nil,
          cancellation_token: CancellationToken.t() | nil,
          metadata: map()
        }

  @type dependency :: t() | nil

  @doc "执行已注入的同一 Provider 依赖，保留成功、失败及取消的完整执行事实。"
  @spec execute(Provider.request_ir() | dependency(), keyword() | Provider.request_ir()) ::
          execution_result()
  def execute(prompt_or_dependency, opts_or_request \\ [])

  def execute(%__MODULE__{} = dependency, %RequestIR{} = request),
    do: execute(dependency, request, request)

  def execute(%__MODULE__{}, _request),
    do: {:error, %{error: %{type: :provider_execution_missing}}}

  # 默认参数由实际 route 补齐；有界操作必须通过 with_params/2 显式给出输出预算。
  def execute(%RequestIR{} = source, opts) when is_list(opts),
    do: execute_gateway(source, source, opts)

  @doc "Execute one selected request from its complete canonical source, retaining the actual adopted IR."
  def execute(
        %__MODULE__{gateway_opts: opts, execute_fn: fun},
        %RequestIR{} = source,
        %RequestIR{} = prepared
      )
      when is_list(opts) and is_function(fun, 1),
      do: execute_gateway(source, prepared, opts)

  def execute(%__MODULE__{} = dependency, %RequestIR{} = source, %RequestIR{} = prepared) do
    if RequestIR.prepared_from?(source, prepared) do
      case RequestIR.select_supply(prepared) do
        {:ok, actual} ->
          invoke_injected(dependency, actual)

        {:error, reason} ->
          {:error, %{error: %{type: :provider_execution_not_admitted, reason: reason}}}
      end
    else
      source_mismatch()
    end
  end

  defp execute_gateway(source, prepared, opts) do
    if RequestIR.prepared_from?(source, prepared) do
      model = Keyword.get(opts, :model)
      params = Keyword.get(opts, :params, InferenceParams.new())

      case prepare_execution(source, prepared, Keyword.get(opts, :request_preparation)) do
        {:ok, request, preflight} ->
          gateway_opts =
            opts
            |> Keyword.drop([:model, :params, :request_preparation])
            |> Keyword.put(:request_preflight, preflight)

          execute_attempt(request, model, params, gateway_opts, MapSet.new())

        {:error, reason} ->
          {:error, %{error: %{type: :provider_execution_not_admitted, reason: reason}}}
      end
    else
      source_mismatch()
    end
  end

  # Only the application preparation callback captures the canonical source.
  # The transport receives the selected value and one measured continuation.
  defp prepare_execution(source, prepared, prepare) when is_function(prepare, 2),
    do: prepare.(source, prepared)

  defp prepare_execution(_source, prepared, nil) do
    with {:ok, request} <- RequestIR.select_supply(prepared), do: {:ok, request, nil}
  end

  defp source_mismatch,
    do:
      {:error,
       %{
         error: %{
           type: :provider_execution_not_admitted,
           reason: :prepared_request_source_mismatch
         }
       }}

  # Existing injected execution/result seams do not gain a physical grant by
  # being normalized into the complete result shape.
  defp invoke_injected(%__MODULE__{execute_fn: fun}, request) when is_function(fun, 1) do
    case fun.(request) do
      {status, facts} when status in [:ok, :error] and is_map(facts) ->
        {status, Map.put_new(facts, :actual_request, request)}

      other ->
        other
    end
  end

  defp invoke_injected(%__MODULE__{result_fn: fun}, request) when is_function(fun, 1) do
    case fun.(request) do
      {:ok, value} -> {:ok, %{result: value, actual_request: request}}
      {:error, reason} -> {:error, %{error: reason, actual_request: request}}
      other -> other
    end
  end

  defp invoke_injected(_dependency, _request),
    do: {:error, %{error: %{type: :provider_execution_missing}}}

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
  @spec complete(Provider.request_ir(), keyword()) :: result()
  def complete(prompt, opts \\ []) do
    # A final-only projection cannot be the session execution contract: it
    # would lose the committed request on failures as well as successes.
    if match?(%RequestIR{context_scope: :session}, prompt) and
         is_function(Keyword.get(opts, :execution_admission), 1) do
      {:error,
       %{type: :provider_execution_not_admitted, reason: :session_execution_result_required}}
    else
      prompt |> execute(opts) |> result()
    end
  end

  @spec dependency(keyword()) :: t()
  def dependency(opts \\ []) do
    cancellation_token = Keyword.get(opts, :cancellation_token)

    %__MODULE__{
      result_fn: fn prompt -> complete(prompt, opts) end,
      execute_fn: fn prompt -> execute(prompt, opts) end,
      purpose: Keyword.get(opts, :purpose),
      route_hint: Keyword.get(opts, :route_hint),
      gateway_opts: opts,
      cancellation_token: cancellation_token,
      metadata: Map.new(Keyword.drop(opts, [:model, :params, :event_sink, :cancellation_token]))
    }
  end

  @spec start_cancellation_token(map()) :: Agent.on_start()
  def start_cancellation_token(metadata \\ %{}), do: CancellationToken.start_link(metadata)

  @spec cancel(dependency() | CancellationToken.t(), CancellationToken.reason()) :: :ok
  def cancel(dependency_or_token, reason \\ :author_cancelled)

  def cancel(%__MODULE__{cancellation_token: token}, reason),
    do: CancellationToken.cancel(token, reason)

  def cancel(token, reason), do: CancellationToken.cancel(token, reason)

  @spec cancelled?(dependency() | CancellationToken.t()) :: boolean()
  def cancelled?(%__MODULE__{cancellation_token: token}), do: CancellationToken.cancelled?(token)
  def cancelled?(token), do: CancellationToken.cancelled?(token)

  @spec with_cancellation_token(dependency(), CancellationToken.t() | nil) :: dependency()
  def with_cancellation_token(%__MODULE__{gateway_opts: opts} = dependency, token)
      when is_list(opts) and is_pid(token) do
    dependency
    |> Map.put(:cancellation_token, token)
    |> rebuild_gateway_execution(Keyword.put(opts, :cancellation_token, token))
  end

  def with_cancellation_token(%__MODULE__{} = dependency, token) when is_pid(token),
    do: %{dependency | cancellation_token: token}

  def with_cancellation_token(dependency, _token), do: dependency

  @doc "显式声明本次 content 是否向作者流式展示；不改变用途路由或私有 reasoning 可见性。"
  def with_content_visibility(%__MODULE__{gateway_opts: opts} = dependency, visibility)
      when is_list(opts) and visibility in [:author, :developer] do
    rebuild_gateway_execution(dependency, Keyword.put(opts, :content_visibility, visibility))
  end

  def with_content_visibility(%__MODULE__{} = dependency, visibility),
    do: %{dependency | metadata: Map.put(dependency.metadata, :content_visibility, visibility)}

  def with_content_visibility(dependency, _visibility), do: dependency

  @spec with_purpose(dependency(), ProviderRun.purpose()) :: dependency()
  def with_purpose(%__MODULE__{gateway_opts: opts} = dependency, purpose)
      when is_list(opts) do
    dependency
    |> Map.put(:purpose, purpose)
    |> rebuild_gateway_execution(Keyword.put(opts, :purpose, purpose))
  end

  def with_purpose(%__MODULE__{} = dependency, purpose),
    do: %{dependency | purpose: purpose}

  def with_purpose(dependency, _purpose), do: dependency

  @doc """
  D6 路由粒度细化通道（tasks/slices/D6-purpose-model-routing.md）：purpose 枚举太粗时
  （如盘点与其他工具共用 :tool），用 route_hint 给 Gateway 的按用途模型路由单独寻址。
  只影响模型路由，不改变 ProviderRun.purpose 归因。
  """
  @spec with_route_hint(dependency(), atom()) :: dependency()
  def with_route_hint(%__MODULE__{gateway_opts: opts} = dependency, route_hint)
      when is_list(opts) do
    dependency
    |> Map.put(:route_hint, route_hint)
    |> rebuild_gateway_execution(Keyword.put(opts, :route_hint, route_hint))
  end

  def with_route_hint(%__MODULE__{} = dependency, route_hint),
    do: %{dependency | route_hint: route_hint}

  def with_route_hint(dependency, _route_hint), do: dependency

  @spec with_params(dependency(), InferenceParams.t()) :: dependency()
  def with_params(%__MODULE__{gateway_opts: opts} = dependency, %InferenceParams{} = params)
      when is_list(opts) do
    rebuild_gateway_execution(dependency, Keyword.put(opts, :params, params))
  end

  def with_params(dependency, _params), do: dependency

  @doc "为同次调用绑定真实业务归属；不改变 Provider 路由或分配第二次执行。"
  @spec with_owner_refs(dependency(), map()) :: dependency()
  def with_owner_refs(%__MODULE__{gateway_opts: opts} = dependency, owner_refs)
      when is_list(opts) and is_map(owner_refs) do
    refs = Map.merge(Keyword.get(opts, :owner_refs, %{}), owner_refs)
    rebuild_gateway_execution(dependency, Keyword.put(opts, :owner_refs, refs))
  end

  def with_owner_refs(%__MODULE__{} = dependency, owner_refs) when is_map(owner_refs),
    do: %{dependency | metadata: Map.put(dependency.metadata, :owner_refs, owner_refs)}

  @doc """
  在 Gateway 已确定真实路由与执行身份、尚未 dispatch 时设置一次准入提交。
  不具备该执行边界的 final-result 替身不能伪造已准入的 Provider 事实。
  """
  @spec with_admission(dependency(), (ProviderRun.t() -> :ok | {:error, term()})) ::
          {:ok, t()} | {:error, :provider_admission_unavailable}
  def with_admission(%__MODULE__{gateway_opts: opts} = dependency, admission)
      when is_list(opts) and is_function(admission, 1) do
    {:ok,
     rebuild_gateway_execution(dependency, Keyword.put(opts, :execution_admission, admission))}
  end

  def with_admission(_dependency, _admission), do: {:error, :provider_admission_unavailable}

  @doc "Bind application-owned request selection and its measured maintenance continuation."
  def with_request_preparation(%__MODULE__{gateway_opts: opts} = dependency, prepare)
      when is_list(opts) and is_function(prepare, 2) do
    rebuild_gateway_execution(dependency, Keyword.put(opts, :request_preparation, prepare))
  end

  def with_request_preparation(dependency, _prepare), do: dependency

  @doc "Only an actual Gateway admission dependency may defer exchange limits to its owner."
  @spec admission_bound?(dependency() | term()) :: boolean()
  def admission_bound?(%__MODULE__{gateway_opts: opts}) when is_list(opts),
    do: is_function(Keyword.get(opts, :execution_admission), 1)

  def admission_bound?(_dependency), do: false

  @spec with_event_sink(dependency(), (execution_result() -> term())) :: dependency()
  def with_event_sink(%__MODULE__{gateway_opts: opts} = dependency, event_sink)
      when is_list(opts) and is_function(event_sink, 1) do
    gateway_opts = Keyword.put(opts, :event_sink, event_sink)
    rebuild_gateway_execution(dependency, gateway_opts)
  end

  def with_event_sink(%__MODULE__{} = dependency, event_sink) when is_function(event_sink, 1) do
    case dependency.execute_fn do
      execute_fn when is_function(execute_fn, 1) ->
        wrapped_execute_fn = fn prompt ->
          execute_fn.(prompt)
          |> tap_event_sink(event_sink)
        end

        %{
          dependency
          | execute_fn: wrapped_execute_fn,
            result_fn: fn prompt -> result(wrapped_execute_fn.(prompt)) end
        }

      _ ->
        wrap_result_fn_with_event_sink(dependency, event_sink)
    end
  end

  def with_event_sink(dependency, _event_sink), do: dependency

  @spec result_fn(dependency()) :: result_fun() | nil
  def result_fn(%__MODULE__{result_fn: result_fn}) when is_function(result_fn, 1),
    do: result_fn

  def result_fn(_dependency), do: nil

  @doc "The adopted request for this execution; adoption alone does not prove physical dispatch."
  def actual_request({_status, %{actual_request: %RequestIR{} = request}}, _original), do: request
  def actual_request(_execution, original), do: original

  @doc "Canonical history additions committed by the runtime owner during this logical execution."
  def committed_messages({_status, %{committed_messages: messages}}), do: messages
  def committed_messages(_execution), do: []

  @doc "Project the final value only after the caller has consumed the full execution facts."
  def result({:ok, %{result: %Result{} = result} = execution}),
    do: {:ok, Result.with_execution(result, execution)}

  def result({:ok, %{result: value}}), do: {:ok, value}
  def result({:error, %{error: error}}), do: {:error, error}
  def result({:error, error}), do: {:error, error}
  def result(other), do: other

  defp rebuild_gateway_execution(%__MODULE__{} = dependency, gateway_opts) do
    wrapped_execute_fn = fn prompt -> execute(prompt, gateway_opts) end

    %{
      dependency
      | gateway_opts: gateway_opts,
        cancellation_token: Keyword.get(gateway_opts, :cancellation_token),
        execute_fn: wrapped_execute_fn,
        result_fn: fn prompt -> complete(prompt, gateway_opts) end
    }
  end

  defp tap_event_sink(execution_result, event_sink) do
    event_sink.(execution_result)
    execution_result
  rescue
    _error -> execution_result
  end

  defp wrap_result_fn_with_event_sink(%__MODULE__{result_fn: result_fn} = dependency, event_sink)
       when is_function(result_fn, 1) do
    wrapped_result_fn = fn prompt ->
      prompt
      |> result_fn.()
      |> synthesize_execution_result(dependency)
      |> tap_event_sink(event_sink)
      |> result()
    end

    %{dependency | result_fn: wrapped_result_fn}
  end

  defp wrap_result_fn_with_event_sink(dependency, _event_sink), do: dependency

  defp synthesize_execution_result(
         {:ok, %{provider_output: %ProviderOutput{}} = result},
         _dependency
       ) do
    output = result.provider_output

    {:ok,
     %{
       provider_run: provider_run!(output, :completed, :author_reasoning),
       events: provider_events!(output, :completed),
       output: output,
       result: ensure_result(result)
     }}
  end

  defp synthesize_execution_result({:ok, %{content: content} = result}, dependency)
       when is_binary(content) do
    output = provider_output!(result, dependency)

    {:ok,
     %{
       provider_run: provider_run!(output, :completed, dependency.purpose || :other),
       events: provider_events!(output, :completed),
       output: output,
       result: ensure_result(result)
     }}
  end

  defp synthesize_execution_result({:error, error}, dependency) do
    output = provider_error_output!(error, dependency)

    {:error,
     %{
       provider_run: provider_run!(output, :failed, dependency.purpose || :other),
       events: provider_events!(output, :failed),
       output: output,
       error: normalize_error(error)
     }}
  end

  defp synthesize_execution_result(other, _dependency), do: other

  defp ensure_result(%Result{} = result), do: result

  defp ensure_result(%{content: content} = result),
    do:
      Result.new(content, nil,
        tool_calls: map_get(result, :tool_calls),
        termination: map_get(result, :termination)
      )

  defp provider_output!(%{content: content} = result, dependency) do
    call_ref = existing_ref(result, :provider_call_ref) || existing_ref(result, :provider_call_id)
    call_ref = call_ref || provider_ref("pcall")
    ref = existing_ref(result, :provider_run_ref) || provider_ref("prun")

    {:ok, output} =
      ProviderOutput.new(%{
        provider_run_ref: ref,
        provider_call_ref: call_ref,
        status: :ok,
        output_type: :text,
        content: provider_output_content(content, result),
        refs: [call_ref | metadata_refs(dependency.metadata)]
      })

    output
  end

  defp provider_output_content(content, result) do
    %{text: content}
    |> maybe_put_content(:tool_calls, map_get(result, :tool_calls))
    |> maybe_put_content(:termination, map_get(result, :termination))
  end

  defp maybe_put_content(map, _key, value) when value in [nil, []], do: map
  defp maybe_put_content(map, key, value), do: Map.put(map, key, value)

  defp map_get(map, key) when is_map(map) and is_atom(key),
    do: Map.get(map, key) || Map.get(map, Atom.to_string(key))

  defp map_get(_map, _key), do: nil

  defp provider_error_output!(error, dependency) do
    ref = provider_ref("prun")
    call_ref = provider_ref("pcall")

    {:ok, output} =
      ProviderOutput.new(%{
        provider_run_ref: ref,
        provider_call_ref: call_ref,
        status: :error,
        output_type: :empty,
        error: normalize_error(error),
        refs: [call_ref | metadata_refs(dependency.metadata)]
      })

    output
  end

  defp provider_run!(%ProviderOutput{} = output, status, purpose) do
    {:ok, run} =
      ProviderRun.new(%{
        provider_run_id: output.provider_run_ref,
        provider_call_ref: output.provider_call_ref,
        purpose: purpose,
        execution_mode: :event_stream,
        status: status,
        owner_refs: %{}
      })

    run
  end

  defp provider_events!(%ProviderOutput{} = output, :completed) do
    [
      provider_event!(output, 1, :started),
      provider_event!(output, 2, :final_output)
    ]
  end

  defp provider_events!(%ProviderOutput{} = output, :failed) do
    [
      provider_event!(output, 1, :started),
      provider_event!(output, 2, :error)
    ]
  end

  defp provider_event!(%ProviderOutput{} = output, sequence, type) do
    {:ok, event} =
      ProviderEvent.new(%{
        event_id: "#{output.provider_run_ref}:#{type}:#{sequence}",
        provider_run_ref: output.provider_run_ref,
        sequence: sequence,
        event_type: type,
        visibility: :developer,
        summary: "provider_event:#{type}",
        refs: [output.provider_call_ref],
        payload: %{}
      })

    event
  end

  defp provider_ref(prefix),
    do: NovelFoundation.ID.unique(prefix)

  defp existing_ref(map, key) when is_map(map) do
    case Map.get(map, key) || Map.get(map, Atom.to_string(key)) do
      value when is_binary(value) and value != "" -> value
      _ -> nil
    end
  end

  defp metadata_refs(metadata) when is_map(metadata) do
    metadata
    |> Map.get(:refs, Map.get(metadata, "refs", []))
    |> case do
      refs when is_list(refs) -> Enum.map(refs, &to_string/1)
      _ -> []
    end
  end

  defp metadata_refs(_metadata), do: []

  defp normalize_error(error) when is_map(error), do: error
  defp normalize_error(reason), do: %{type: :provider_error, message: inspect(reason)}
end

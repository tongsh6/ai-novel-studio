defmodule NovelAgent.Provider.Gateway do
  @moduledoc """
  Provider Gateway — 统一的 provider 路由入口。

  所有 caller（Router / Executor / LongRunner）通过 Gateway 调用 LLM，
  不直接依赖具体 adapter。Gateway 负责：

  1. 按配置选择 adapter
  2. 调用失败时直接返回错误——不切换到替代执行路径（产品不应在 LLM 不可用时冒充可用）
  3. 将旧版 `{:ok, content_string}` 自动包装为 `{:ok, %Result{}}`

  ## 配置

      config :novel_agent, :provider,
        default: :lmstudio

      config :novel_agent, NovelAgent.Provider.LMStudio,
        endpoint: "http://localhost:1234/v1",
        model: "qwen/qwen3.8-27b"
  """

  require Logger
  require NovelTelemetry.LogEmit, as: LogEmit

  alias NovelAgent.Provider
  alias NovelAgent.Provider.AdapterExecution
  alias NovelAgent.Provider.InferenceParams
  alias NovelAgent.Provider.Result
  alias NovelAgent.Provider.RuntimeConfig
  alias NovelAgent.Provider.TimeoutPolicy
  alias NovelCommon.CapabilityProfile
  alias NovelCommon.Contracts.ProviderEvent
  alias NovelCommon.Contracts.ProviderOutput
  alias NovelCommon.Contracts.ProviderRun
  alias NovelCommon.RequestIR
  alias NovelCommon.SystemIdentity
  alias NovelFoundation.UpstreamError
  alias NovelTelemetry.LogContext

  @provider_modules %{
    lmstudio: Provider.LMStudio,
    splash: Provider.Splash,
    strata: Provider.Strata,
    anthropic: Provider.Anthropic,
    deepseek: Provider.DeepSeek,
    openai: Provider.OpenAI,
    openai_subscription: Provider.OpenAISubscription,
    minimax: Provider.Minimax,
    minimax_cn: Provider.MinimaxCN,
    zhipu: Provider.Zhipu,
    kimi: Provider.Kimi,
    gemini: Provider.Gemini
  }

  @provider_descriptors %{
    lmstudio: %{
      label: "LM Studio",
      requires_api_key: false,
      supports_api_key: false,
      supports_endpoint: true,
      # M6 对照（2026-08-26）：qwen3.8 族请求级 reasoning_effort 实证有效，
      # 思考控制对 LM Studio 放开（作者关思考→adapter 发 "none"）。
      supports_thinking: true,
      supports_streaming: true,
      supports_cancellation: true
    },
    # 本地 Strata（Strata App 统一推理后台）：产品只连 App 管理的唯一统一入口
    # （默认 http://127.0.0.1:47831/v1，2026-10-22 方案修正），不在设置页逐 profile
    # 配端点，因此 supports_endpoint=false；部署侧仍可经 NOVEL_STRATA_ENDPOINT 覆盖。
    # 统一入口默认无 Key，也支持部署侧访问 Key；思考走请求级顶层 reasoning_effort。
    strata: %{
      label: "Strata",
      requires_api_key: false,
      supports_api_key: true,
      supports_endpoint: false,
      supports_thinking: true,
      supports_streaming: true,
      supports_cancellation: true
    },
    # 本地 Splash（Splash App / `splash serve` 管理的 OpenAI 兼容服务）：默认
    # http://127.0.0.1:8000/v1，模型由 Splash 管理（未显式选择时请求不带 model）。
    # 与 Strata 不同，Splash 端口可由本机 `--port` 调整，因此端点允许作者在设置页
    # 配置；默认无 Key，也支持部署侧访问 Key；思考走请求级顶层 reasoning_effort。
    splash: %{
      label: "Splash",
      requires_api_key: false,
      supports_api_key: true,
      supports_endpoint: true,
      supports_thinking: true,
      supports_streaming: true,
      supports_cancellation: true
    },
    anthropic: %{
      label: "Anthropic",
      requires_api_key: true,
      supports_api_key: true,
      supports_endpoint: false,
      supports_thinking: false,
      supports_streaming: true,
      supports_cancellation: true
    },
    deepseek: %{
      label: "DeepSeek",
      requires_api_key: true,
      supports_api_key: true,
      supports_endpoint: true,
      supports_thinking: true,
      supports_streaming: true,
      supports_cancellation: true
    },
    openai: %{
      label: "OpenAI（API Key）",
      requires_api_key: true,
      supports_api_key: true,
      supports_endpoint: true,
      supports_thinking: false,
      supports_streaming: true,
      supports_cancellation: true
    },
    openai_subscription: %{
      label: "OpenAI（订阅）",
      requires_api_key: true,
      supports_api_key: true,
      supports_endpoint: true,
      supports_thinking: false,
      supports_streaming: true,
      supports_cancellation: true
    },
    minimax: %{
      label: "Minimax (国际版)",
      requires_api_key: true,
      supports_api_key: true,
      supports_endpoint: true,
      supports_thinking: false,
      supports_streaming: true,
      supports_cancellation: true
    },
    minimax_cn: %{
      label: "Minimax (国内版)",
      requires_api_key: true,
      supports_api_key: true,
      supports_endpoint: true,
      supports_thinking: false,
      supports_streaming: true,
      supports_cancellation: true
    },
    zhipu: %{
      label: "智谱",
      requires_api_key: true,
      supports_api_key: true,
      supports_endpoint: true,
      supports_thinking: false,
      supports_streaming: true,
      supports_cancellation: true
    },
    kimi: %{
      label: "Kimi",
      requires_api_key: true,
      supports_api_key: true,
      supports_endpoint: true,
      supports_thinking: false,
      supports_streaming: true,
      supports_cancellation: true
    },
    gemini: %{
      label: "Gemini",
      requires_api_key: true,
      supports_api_key: true,
      supports_endpoint: true,
      supports_thinking: false,
      supports_streaming: true,
      supports_cancellation: true
    }
  }

  @type result :: {:ok, Result.t()} | {:error, map()}
  @type execution_success :: %{
          optional(:actual_request) => RequestIR.t(),
          optional(:committed_messages) => [map()],
          provider_run: ProviderRun.t(),
          events: [ProviderEvent.t()],
          output: ProviderOutput.t(),
          result: Result.t()
        }
  @type execution_error :: %{
          optional(:actual_request) => RequestIR.t(),
          optional(:committed_messages) => [map()],
          provider_run: ProviderRun.t(),
          events: [ProviderEvent.t()],
          output: ProviderOutput.t() | nil,
          error: map()
        }
  @type execution_result :: {:ok, execution_success()} | {:error, execution_error()}
  @type provider_config :: %{
          optional(:provider) => atom() | String.t(),
          optional(:model) => String.t() | nil,
          optional(:endpoint) => String.t() | nil,
          optional(:api_key) => String.t() | nil,
          optional(:clear_api_key) => boolean() | String.t() | nil,
          optional(:thinking) => String.t() | atom() | nil,
          optional(:reasoning_effort) => String.t() | nil
        }

  @doc """
  通过统一 provider execution stream 执行一次 provider 调用。

  Gateway 只负责选择 adapter、生成 provider execution context、记录入口日志。
  adapter 唯一执行入口是 `Provider.execute/5`（`complete/4` 已退役）；final-only
  结果由 adapter execution boundary 物化为同一套 ProviderRun / ProviderEvent /
  ProviderOutput 事实。应用层不得在这里之外再新增 complete-vs-stream 分支。
  """
  # 缺陷九（2026-07-20）：默认值必须走 InferenceParams.new/1（带 max_tokens 止血阀），
  # 不能是裸 %InferenceParams{}（defstruct 字段全 nil=无界）。全仓 3 处默认值funnel
  # 之一——Execution.execute/2、Gateway.complete/3 同类，三处必须同步，否则任一处漏改
  # 就有调用路径绕过止血阀（实测：正文起草 purpose: :writer 走的正是 execution.ex 那处，
  # 曾经真实跑到 36000+ token 未停）。
  @spec execute(Provider.request_ir(), String.t() | nil, InferenceParams.t(), keyword()) ::
          execution_result()
  def execute(
        %RequestIR{supply: %{}} = ir,
        model \\ nil,
        params \\ InferenceParams.new(),
        opts \\ []
      ) do
    provider_name = Keyword.get(opts, :provider, default_provider())
    route = execution_route(provider_name, model, opts)
    ctx = request_context(provider_name, route, ir, opts)
    started = System.monotonic_time(:millisecond)

    LogContext.with_provider_call(ctx.provider_call_ref, ctx.provider_run_id, nil, fn ->
      LogEmit.emit(:provider_gateway, :complete, :start, %{
        provider: provider_name,
        model: ctx.model_name,
        purpose: ctx.purpose,
        route_hint: Keyword.get(opts, :route_hint)
      })

      execution = execute_admitted(route, ir, params, bind_request_preflight(ctx, opts), opts)
      emit_provider_execution_result(provider_name, ctx.model_name, execution, started)
      execution
    end)
  end

  @doc "Measure two selected windows on one frozen route without dispatching generation."
  def measure_pair(
        %RequestIR{supply: %{}} = original,
        %RequestIR{supply: %{}} = candidate,
        opts \\ []
      ) do
    provider_name = Keyword.get(opts, :provider, default_provider())
    route = execution_route(provider_name, Keyword.get(opts, :model), opts)
    params = Keyword.get(opts, :params, InferenceParams.new())
    ctx = request_context(provider_name, route, original, opts)

    # Only adapters with the existing prepared continuation can measure without
    # dispatch. An extension's ordinary execution is not a count-only fallback.
    with true <- prepared_request_admission?(route) || {:error, :count_unavailable},
         {:prepared, before, _} <- prepare_request(route, original, params, ctx),
         {:prepared, after_count, _} <- prepare_request(route, candidate, params, ctx) do
      {:ok, AdapterExecution.initialized_run(before),
       AdapterExecution.initialized_run(after_count)}
    end
  end

  defp request_context(provider_name, route, ir, opts) do
    provider_call_ref = Keyword.get(opts, :provider_call_ref) || provider_call_ref()
    owner_refs = Keyword.get(opts, :owner_refs, %{})

    owner_refs =
      if is_function(Keyword.get(opts, :execution_admission), 1),
        do:
          owner_refs
          |> Map.put_new(:logical_step_ref, provider_call_ref)
          |> Map.put_new(:attempt_index, 1),
        else: owner_refs

    %{
      provider_name: provider_name,
      model_name: route_model_name(route),
      provider_call_ref: provider_call_ref,
      provider_run_id: Keyword.get(opts, :provider_run_id) || provider_run_id(),
      purpose: Keyword.get(opts, :purpose, :conversation),
      content_visibility: Keyword.get(opts, :content_visibility, :developer),
      owner_refs: owner_refs,
      event_sink: Keyword.get(opts, :event_sink),
      cancellation_token: Keyword.get(opts, :cancellation_token),
      system_identity_ref: SystemIdentity.identity_ref(),
      finite_mode: Map.get(ir.projection, :finite_mode)
    }
  end

  @doc """
  便捷入口：执行已选定的 RequestIR，只返回 final `%Result{}`。

  这是 `execute/4` 的便利投影——仍走同一 provider execution stream、同一实际 route
  能力门与同一 `CallRef/RunRef` 绑定，不是第二条执行路径。需要 ProviderRun / 事件
  事实的调用方应直接消费 `execute/4`。`prompt` 必须是已选定的 `%RequestIR{}`。
  LLM 不可用时返回 `{:error, error}`——不切换到替代执行路径，让上层告知用户。
  """
  @spec complete(Provider.request_ir(), String.t() | nil, InferenceParams.t()) :: result()
  def complete(prompt, model \\ nil, params \\ InferenceParams.new()) do
    case execute(prompt, model, params) do
      {:ok, %{result: %Result{} = result}} ->
        {:ok, result}

      {:error, %{error: error}} ->
        Logger.warning(
          "[提供者网关] #{default_provider()} 调用失败：#{get_in(error, [:message]) || inspect(error)}"
        )

        {:error, error}
    end
  end

  @doc """
  当前 provider 的轻量健康检查——不发送 LLM 请求，不消耗 token。
  各 adapter 自行实现：LM Studio 查 /v1/models，Anthropic 检查 API key。
  """
  @spec health_check() :: :ok | {:error, map()}
  def health_check do
    provider_name = default_provider()

    case Map.fetch(provider_modules(), provider_name) do
      {:ok, module} ->
        state = build_state(provider_name, module)
        module.health_check(state)

      :error ->
        {:error, %{message: "unknown provider: #{provider_name}"}}
    end
  end

  @doc """
  返回当前默认 provider 的可展示元数据。

  这是 health/status UI 的契约来源；上层不需要知道具体 adapter 的配置模块。
  """
  @spec provider_metadata() :: %{provider: atom(), model: String.t() | nil}
  def provider_metadata do
    provider_name = default_provider()

    model =
      case Map.fetch(provider_modules(), provider_name) do
        {:ok, module} ->
          provider_name
          |> build_state(module)
          |> Map.get(:model)
          |> normalize_model()

        :error ->
          nil
      end

    %{provider: provider_name, model: model}
  end

  @doc "返回当前已注册的 provider 列表。"
  @spec registered_providers() :: [atom()]
  def registered_providers, do: provider_modules() |> Map.keys()

  @doc "返回 provider 设置页所需的只读选项；不会返回 secret。"
  @spec provider_options() :: %{current_provider: atom(), providers: [map()]}
  def provider_options do
    current_provider = default_provider()

    providers =
      provider_modules()
      |> Map.keys()
      |> Enum.sort()
      |> Enum.map(&provider_option(&1, current_provider))

    %{current_provider: current_provider, providers: providers}
  end

  @doc "保存当前运行时 provider 选择与配置。"
  @spec configure_provider(provider_config()) ::
          {:ok, %{provider: atom(), model: String.t() | nil}} | {:error, map()}
  def configure_provider(attrs) when is_map(attrs) do
    with {:ok, provider} <- fetch_provider(attrs),
         {:ok, module} <- fetch_module(provider),
         {:ok, config} <- normalize_provider_config(provider, attrs) do
      merged_config =
        merged_config(provider, module, config, clear_api_key?: clear_api_key?(attrs))

      RuntimeConfig.put_provider_config(provider, merged_config)
      RuntimeConfig.put_current_provider(provider)

      state = build_state(provider, module)
      {:ok, %{provider: provider, model: normalize_model(Map.get(state, :model))}}
    end
  end

  @doc """
  使用传入配置做一次真实连接探测（GET /models），不改变当前运行时选择。

  与轻量的 `health_check/0`（顶栏被动轮询用，仅查本地配置）不同，这里是用户
  主动点击"测试连接"触发的真实网络请求：验证端点可达 + API key 有效 + 网络通。
  走 `list_models`（GET /models），不消耗生成 token。无 `list_models` 的 provider
  回退到本地 `health_check`。
  """
  @spec test_provider(provider_config()) ::
          {:ok, %{provider: atom(), model: String.t() | nil}} | {:error, map()}
  def test_provider(attrs) when is_map(attrs) do
    with {:ok, provider} <- fetch_provider(attrs),
         {:ok, module} <- fetch_module(provider),
         {:ok, config} <- normalize_provider_config(provider, attrs) do
      state = build_state(provider, module, config, clear_api_key?: clear_api_key?(attrs))
      metadata = %{provider: provider, model: normalize_model(Map.get(state, :model))}

      case probe_connection(module, state) do
        :ok -> {:ok, metadata}
        {:error, error} -> {:error, Map.put(metadata, :error, error)}
      end
    end
  end

  # 真实连接探测：优先用 list_models（GET /models）发一次真实网络请求，验证
  # 端点/key/网络且不消耗生成 token。无 list_models 的 provider 回退到 health_check。
  defp probe_connection(module, state) do
    if Code.ensure_loaded?(module) and function_exported?(module, :list_models, 1) do
      case module.list_models(state) do
        {:ok, _models} -> :ok
        {:error, error} -> {:error, error}
      end
    else
      module.health_check(state)
    end
  end

  @doc "使用传入配置实时拉取 provider 当前可用模型列表，不改变当前运行时选择。"
  @spec provider_models(provider_config()) ::
          {:ok, %{provider: atom(), models: [map()]}} | {:error, map()}
  def provider_models(attrs) when is_map(attrs) do
    with {:ok, provider} <- fetch_provider(attrs),
         {:ok, module} <- fetch_module(provider) do
      provider_models(provider, module, attrs)
    end
  end

  # ---- private ----

  defp provider_models(provider, module, attrs) do
    if Code.ensure_loaded?(module) and function_exported?(module, :list_models, 1) do
      with {:ok, config} <- normalize_provider_config(provider, attrs) do
        state = build_state(provider, module, config, clear_api_key?: clear_api_key?(attrs))
        provider_models_result(provider, module.list_models(state))
      end
    else
      {:ok, %{provider: provider, models: []}}
    end
  end

  defp provider_models_result(provider, {:ok, models}) do
    {:ok, %{provider: provider, models: normalize_model_options(models)}}
  end

  defp provider_models_result(provider, {:error, error}) do
    {:error,
     %{
       provider: provider,
       error: normalize_error(error),
       message: error_message(error, "模型列表加载失败")
     }}
  end

  # 路由只解析一次：adapter state、HTTP model、运行事实与超时共享同一配置快照。
  defp execution_route(provider_name, model, opts) do
    case Map.fetch(provider_modules(), provider_name) do
      {:ok, module} ->
        config = merged_config(provider_name, module, [], [])
        selected = model || Keyword.get(opts, :model) || purpose_route_model(config, opts)
        config = execution_model_config(config, selected)
        state = state_from_config(module, config)

        {:ok,
         %{
           module: module,
           state: state,
           model_name: Map.get(state, :model) || config[:model] || "unconfigured",
           timeout_policy: TimeoutPolicy.resolve(provider_name, config)
         }}

      :error ->
        {:error,
         UpstreamError.new(:provider_internal, "unknown provider: #{provider_name}", "gateway")}
    end
  end

  defp bind_request_preflight(ctx, opts) do
    case Keyword.get(opts, :request_preflight) do
      preflight when is_function(preflight, 1) -> Map.put(ctx, :request_preflight, preflight)
      nil -> ctx
    end
  end

  defp execution_model_config(config, nil) do
    # 显式 nil 是本地后台自行选择模型，不能把日志占位值写入 HTTP。
    inherited_model = Application.get_env(:novel_agent, :provider, [])[:model]
    if inherited_model, do: Keyword.put_new(config, :model, inherited_model), else: config
  end

  defp execution_model_config(config, model), do: Keyword.put(config, :model, model)

  defp route_model_name({:ok, route}), do: route.model_name
  defp route_model_name({:error, _error}), do: "unconfigured"

  # Native adapters bind admission at the prepared SSE body, without resolving a second route.
  # Extensions without that contract retain entry admission, using the same admission owner.
  defp execute_admitted(route, ir, params, ctx, opts) do
    ctx = Map.put(ctx, :execution_admission, Keyword.get(opts, :execution_admission))

    execution = execute_selected(route, ir, params, ctx)
    resolve_preflight(execution, route, params, {ir, []})
  end

  defp execute_selected(route, request, params, ctx) do
    if prepared_request_admission?(route) do
      execute_provider(route, request, params, ctx)
    else
      with {:ok, ctx} <- AdapterExecution.admit(ctx),
           do: execute_provider(route, request, params, ctx)
    end
  end

  # Only adapter-owned prepared continuations may dispatch. Every candidate
  # uses the frozen route/parameters and the same ungranted physical identity.

  defp resolve_preflight(
         {:reprepare, original, candidate, select, dispatch},
         route,
         params,
         adopted
       ) do
    next =
      with {:prepared, measured, send_candidate} <-
             prepare_request(route, candidate, params, original) do
        choice = select.(AdapterExecution.initialized_run(measured))
        finish_reprepare(choice, {original, dispatch}, {measured, send_candidate}, candidate)
      end

    resolve_preflight(next, route, params, adopted)
  end

  defp resolve_preflight(
         {:continue_preflight, ctx, dispatch, request, messages, continuation},
         route,
         params,
         {_adopted, committed}
       ) do
    next =
      with :ok <- AdapterExecution.check_cancelled(ctx) do
        ctx
        |> Map.put(:request_preflight, continuation)
        |> AdapterExecution.preflight()
        |> resume_preflight(dispatch)
      end

    # The accepted checkpoint is canonical even if the next preparation is
    # cancelled, stale, fails, or cannot reduce the input further.
    resolve_preflight(next, route, params, {request, committed ++ messages})
  end

  defp resolve_preflight({status, facts}, _route, _params, {adopted, committed})
       when status in [:ok, :error] and is_map(facts) do
    facts = if adopted, do: Map.put_new(facts, :actual_request, adopted), else: facts
    {status, Map.update(facts, :committed_messages, committed, &(committed ++ &1))}
  end

  defp resolve_preflight(result, _route, _params, _adopted), do: result

  defp resume_preflight({:ok, ctx}, dispatch), do: dispatch.(ctx)

  defp resume_preflight({:reprepare, ctx, candidate, select}, dispatch),
    do: {:reprepare, ctx, candidate, select, dispatch}

  defp resume_preflight(error, _dispatch), do: error

  defp finish_reprepare(
         {:continue_candidate, metadata, messages, continuation},
         _original,
         {ctx, dispatch},
         request
       ),
       do:
         {:continue_preflight, Map.put(ctx, :preflight_metadata, metadata), dispatch, request,
          messages, continuation}

  defp finish_reprepare({:use_candidate, metadata, messages}, _original, {ctx, dispatch}, request) do
    {status, facts} = dispatch.(Map.put(ctx, :preflight_metadata, metadata))
    {status, Map.merge(facts, %{actual_request: request, committed_messages: messages})}
  end

  defp finish_reprepare({:use_original, metadata}, {ctx, dispatch}, _candidate, _request),
    do: dispatch.(Map.put(ctx, :preflight_metadata, metadata))

  defp finish_reprepare({:error, reason}, {ctx, _dispatch}, _candidate, _request),
    do: AdapterExecution.reject_admission(AdapterExecution.initialized_run(ctx), reason)

  defp prepare_request(route, request, params, original) do
    ctx =
      original
      |> Map.drop([:request_capacity, :preflight_metadata])
      |> Map.put(:prepare_only, true)

    with :ok <- AdapterExecution.check_cancelled(original),
         {:prepared, measured, dispatch} <- execute_provider(route, request, params, ctx),
         :ok <- AdapterExecution.check_cancelled(measured) do
      {:prepared, measured, dispatch}
    end
  end

  defp prepared_request_admission?({:ok, %{module: module}}),
    do:
      function_exported?(module, :prepared_request_admission?, 0) and
        module.prepared_request_admission?()

  defp prepared_request_admission?(_route), do: false

  defp execute_provider({:ok, route}, %RequestIR{} = ir, params, ctx) do
    case ir_capability_gate(route, ir) do
      :ok ->
        ctx = Map.put(ctx, :timeout_policy, route.timeout_policy)

        result =
          with_request_scope(ctx, ir.refs, fn ->
            execute_adapter(route.module, route.state, route.model_name, ir, params, ctx)
          end)

        bind_prepared_dispatch(result, ir.refs)

      {:error, error} ->
        AdapterExecution.materialize_not_dispatched({:error, error}, ctx)
    end
  end

  defp execute_provider({:error, error}, _prompt, _params, ctx) do
    error
    |> UpstreamError.to_error_tuple()
    |> AdapterExecution.materialize_not_dispatched(ctx)
  end

  # The same request scope owns immediate execution and delayed prepared
  # dispatch. A replacement candidate never inherits the initial refs.
  defp bind_prepared_dispatch({:prepared, ctx, dispatch}, refs),
    do: {:prepared, ctx, scoped_dispatch(dispatch, refs)}

  defp bind_prepared_dispatch({:reprepare, ctx, candidate, select, dispatch}, refs),
    do: {:reprepare, ctx, candidate, select, scoped_dispatch(dispatch, refs)}

  defp bind_prepared_dispatch(result, _refs), do: result

  defp scoped_dispatch(dispatch, refs),
    do: fn ctx -> with_request_scope(ctx, refs, fn -> dispatch.(ctx) end) end

  defp with_request_scope(ctx, refs, fun),
    do: LogContext.with_provider_call(ctx.provider_call_ref, ctx.provider_run_id, refs, fun)

  # 能力只按本次实际 route 的 module/state 派生一次；请求自带的 capability_profile
  # 不参与判定。finite_mode 只对实际缺失项生效，不能伪装完整 AgentRun。
  defp ir_capability_gate(route, %RequestIR{} = ir) do
    missing =
      route.module
      |> CapabilityProfile.from_adapter(route.state)
      |> CapabilityProfile.missing()

    finite_mode = Map.get(ir.projection, :finite_mode)

    if missing == [] or CapabilityProfile.finite_mode_covers?(finite_mode, missing) do
      :ok
    else
      {:error, CapabilityProfile.rejection(route.module, missing)}
    end
  end

  defp execute_adapter(module, state, model, prompt, params, ctx),
    do: module.execute(state, model, prompt, params, ctx)

  defp provider_run_id, do: NovelFoundation.ID.unique("prun")
  defp provider_call_ref, do: NovelFoundation.ID.unique("pcall")

  defp emit_provider_execution_result(provider_name, model, execution, started) do
    duration = System.monotonic_time(:millisecond) - started

    case execution do
      {:ok, %{result: %Result{} = provider_result}} ->
        LogEmit.emit(:provider_gateway, :complete, :done, %{
          provider: provider_name,
          model: result_model(provider_result, model),
          duration_ms: duration
        })

      {:error, %{error: error}} ->
        LogEmit.emit(:provider_gateway, :complete, :error, %{
          provider: provider_name,
          model: model,
          duration_ms: duration,
          reason_code: Map.get(error, :type, :provider_error),
          outcome_detail: Map.get(error, :message)
        })

      _ ->
        LogEmit.emit(:provider_gateway, :complete, :error, %{
          provider: provider_name,
          model: model,
          duration_ms: duration,
          reason_code: :provider_error
        })
    end
  end

  defp result_model(%Result{usage: %{model: provider_model}}, _fallback)
       when is_binary(provider_model) and provider_model != "",
       do: provider_model

  defp result_model(%Result{}, fallback), do: fallback

  defp provider_option(provider, current_provider) do
    module = Map.fetch!(provider_modules(), provider)
    state = build_state(provider, module)

    descriptor =
      %{
        label: to_string(provider),
        requires_api_key: false,
        supports_api_key: false,
        supports_endpoint: false,
        supports_thinking: false,
        supports_streaming: false,
        supports_cancellation: false
      }
      |> Map.merge(Map.get(@provider_descriptors, provider, %{}))

    # 展示能力与执行能力同源：streaming 取 adapter 的可证声明，而不是 descriptor 猜测。
    capabilities = CapabilityProfile.from_adapter(module, state)

    descriptor
    |> Map.merge(%{supports_streaming: Map.get(capabilities, :streaming, false)})
    |> Map.merge(%{
      id: provider,
      current: provider == current_provider,
      model: normalize_model(Map.get(state, :model)),
      endpoint: normalize_endpoint(Map.get(state, :endpoint)),
      api_key_configured: api_key_configured?(state)
    })
  end

  defp build_state(provider, module, override_config \\ [], opts \\ []) do
    state_from_config(module, merged_config(provider, module, override_config, opts))
  end

  defp state_from_config(module, config) do
    if Code.ensure_loaded?(module) and function_exported?(module, :from_config, 0) do
      if function_exported?(module, :from_config, 1) do
        module.from_config(config)
      else
        module.from_config()
      end
    else
      module.__struct__()
    end
  end

  defp provider_modules do
    extra =
      Application.get_env(:novel_agent, :extra_providers, [])
      |> Map.new()

    Map.merge(@provider_modules, extra)
  end

  defp default_provider do
    case RuntimeConfig.current_provider() do
      provider when is_atom(provider) and not is_nil(provider) ->
        provider

      _ ->
        Application.get_env(:novel_agent, :provider, [])
        |> Keyword.get(:default, :lmstudio)
    end
  end

  # D6 按用途路由（tasks/slices/D6-purpose-model-routing.md）：provider 配置里的
  # purpose_models 表（作者在模型设置里按用途覆盖；表空/键缺失=跟随全局默认模型）。
  # route_hint 先于 purpose——粒度细化通道（盘点 purpose=:tool 与其他工具共键，靠
  # route_hint 单独寻址）。未知键一律忽略（诚实跟随全局，不猜）。
  @purpose_route_key_names %{
    "writer" => :writer,
    "planner" => :planner,
    "evaluator" => :evaluator,
    "fact_inventory" => :fact_inventory
  }
  @purpose_route_keys Map.values(@purpose_route_key_names)

  defp purpose_route_model(config, opts) do
    route_key = Keyword.get(opts, :route_hint) || Keyword.get(opts, :purpose)

    if route_key in @purpose_route_keys do
      case config[:purpose_models] do
        %{} = models -> Map.get(models, route_key)
        _ -> nil
      end
    end
  end

  defp fetch_provider(attrs) do
    provider = Map.get(attrs, :provider) || Map.get(attrs, "provider")

    cond do
      is_atom(provider) and Map.has_key?(provider_modules(), provider) ->
        {:ok, provider}

      is_atom(provider) ->
        unknown_provider_error(provider)

      is_binary(provider) ->
        with {:ok, provider} <- safe_existing_atom(provider),
             true <- Map.has_key?(provider_modules(), provider) do
          {:ok, provider}
        else
          _ -> unknown_provider_error(provider)
        end

      true ->
        {:error, %{message: "provider is required", type: :invalid_provider}}
    end
  end

  defp fetch_module(provider) do
    case Map.fetch(provider_modules(), provider) do
      {:ok, module} -> {:ok, module}
      :error -> unknown_provider_error(provider)
    end
  end

  defp unknown_provider_error(provider) do
    {:error, %{message: "unknown provider: #{provider}", type: :invalid_provider}}
  end

  defp safe_existing_atom(value) do
    {:ok, String.to_existing_atom(value)}
  rescue
    ArgumentError -> {:error, :invalid_provider}
  end

  defp normalize_provider_config(provider, attrs) do
    endpoint = provider_endpoint_input(provider, attrs)

    with :ok <- validate_endpoint(provider, endpoint) do
      config =
        [
          model: optional_string(attrs, :model),
          endpoint: endpoint,
          api_key: optional_string(attrs, :api_key),
          thinking: normalize_thinking(optional_string(attrs, :thinking)),
          reasoning_effort: optional_string(attrs, :reasoning_effort),
          purpose_models: normalize_purpose_models(attrs)
        ]
        |> Enum.reject(fn
          {_key, nil} -> true
          _entry -> false
        end)

      {:ok, config}
    end
  end

  # 2026-10-22：不支持自定义端点的 provider（Strata App 统一推理后台）忽略调用方
  # 传入的 endpoint —— 否则旧版保存的 8081 per-profile 端点会穿透进来，把产品重新
  # 指回被 App 接管前的引擎端口。部署侧覆盖走应用配置/env，不经过设置页。
  defp provider_endpoint_input(provider, attrs) do
    descriptor = Map.get(@provider_descriptors, provider, %{})

    if Map.get(descriptor, :supports_endpoint, false) do
      optional_string(attrs, :endpoint)
    end
  end

  # 配置入口的 purpose_models 归一：只收白名单键、非空字符串值；空表归 nil
  # （reject 后不落配置=跟随全局）。
  defp normalize_purpose_models(attrs) do
    case Map.get(attrs, :purpose_models) || Map.get(attrs, "purpose_models") do
      %{} = map ->
        map
        |> Enum.reduce(%{}, &put_route_entry(&2, &1))
        |> case do
          empty when map_size(empty) == 0 -> nil
          models -> models
        end

      _ ->
        nil
    end
  end

  defp put_route_entry(acc, {key, value}) do
    with {:ok, route_key} <- route_key_from(key),
         model when is_binary(model) <- non_empty_string(value) do
      Map.put(acc, route_key, model)
    else
      _ -> acc
    end
  end

  defp route_key_from(key) when is_atom(key), do: route_key_from(Atom.to_string(key))

  defp route_key_from(key) when is_binary(key),
    do: Map.fetch(@purpose_route_key_names, key)

  defp route_key_from(_key), do: :error

  defp non_empty_string(value) when is_binary(value) do
    case String.trim(value) do
      "" -> nil
      trimmed -> trimmed
    end
  end

  defp non_empty_string(_value), do: nil

  defp validate_endpoint(_provider, nil), do: :ok

  defp validate_endpoint(provider, endpoint) do
    descriptor = Map.get(@provider_descriptors, provider, %{})

    if Map.get(descriptor, :supports_endpoint, false) do
      case URI.parse(endpoint) do
        %URI{scheme: scheme, host: host} when scheme in ["http", "https"] and is_binary(host) ->
          :ok

        _ ->
          {:error,
           %{
             message: "端点必须是完整的 http(s) URL。",
             type: :invalid_endpoint
           }}
      end
    else
      :ok
    end
  end

  defp optional_string(attrs, key) do
    value = Map.get(attrs, key) || Map.get(attrs, Atom.to_string(key))

    case value do
      value when is_binary(value) ->
        trimmed = String.trim(value)
        if trimmed == "", do: nil, else: trimmed

      _ ->
        nil
    end
  end

  defp normalize_thinking(value) when value in ["enabled", "disabled"], do: value
  defp normalize_thinking(_value), do: nil

  defp clear_api_key?(attrs) do
    value = Map.get(attrs, :clear_api_key) || Map.get(attrs, "clear_api_key")
    value == true or value == "true"
  end

  defp merged_config(provider, module, override_config, opts) do
    base_config = Application.get_env(:novel_agent, module, [])
    runtime_config = RuntimeConfig.provider_config(provider)

    base_config
    |> Keyword.merge(runtime_config)
    |> maybe_clear_api_key(opts)
    |> Keyword.merge(override_config)
  end

  defp maybe_clear_api_key(config, opts) do
    if Keyword.get(opts, :clear_api_key?, false) do
      Keyword.delete(config, :api_key)
    else
      config
    end
  end

  defp normalize_model(model) when is_binary(model) and model != "", do: model
  defp normalize_model(_model), do: nil

  defp normalize_endpoint(endpoint) when is_binary(endpoint) and endpoint != "", do: endpoint
  defp normalize_endpoint(_endpoint), do: nil

  defp normalize_model_options(models) when is_list(models) do
    models
    |> Enum.flat_map(&normalize_model_option/1)
    |> Enum.uniq_by(& &1.id)
  end

  defp normalize_model_options(_models), do: []

  defp normalize_model_option(model) when is_map(model) do
    id = Map.get(model, :id) || Map.get(model, "id")
    label = Map.get(model, :label) || Map.get(model, "label") || id
    owned_by = Map.get(model, :owned_by) || Map.get(model, "owned_by")

    if is_binary(id) and String.trim(id) != "" do
      [
        %{
          id: String.trim(id),
          label: normalize_model_label(label, id),
          owned_by: normalize_optional_value(owned_by)
        }
      ]
    else
      []
    end
  end

  defp normalize_model_option(_model), do: []

  defp normalize_model_label(label, fallback) when is_binary(label) do
    trimmed = String.trim(label)
    if trimmed == "", do: fallback, else: trimmed
  end

  defp normalize_model_label(_label, fallback), do: fallback

  defp normalize_optional_value(value) when is_binary(value) do
    trimmed = String.trim(value)
    if trimmed == "", do: nil, else: trimmed
  end

  defp normalize_optional_value(_value), do: nil

  defp normalize_error(error) when is_map(error), do: error
  defp normalize_error(error), do: %{message: inspect(error)}

  defp error_message(error, fallback) when is_map(error) do
    Map.get(error, :message) || Map.get(error, "message") || fallback
  end

  defp error_message(_error, fallback), do: fallback

  defp api_key_configured?(state) do
    case Map.get(state, :api_key) do
      key when is_binary(key) -> String.trim(key) != ""
      _ -> false
    end
  end
end
